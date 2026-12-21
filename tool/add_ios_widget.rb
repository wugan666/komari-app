#!/usr/bin/env ruby
# 往 Flutter 的 Runner.xcodeproj 里加入 WidgetKit 小组件 target（可重复执行）。
# 依赖：gem install xcodeproj。用法：ruby tool/add_ios_widget.rb
require 'xcodeproj'

ROOT = File.expand_path('..', __dir__)
project_path = File.join(ROOT, 'ios', 'Runner.xcodeproj')
project = Xcodeproj::Project.open(project_path)

DEPLOYMENT = '17.0'
WIDGET = 'KomariWidget'
runner = project.targets.find { |t| t.name == 'Runner' }
abort 'Runner target not found' unless runner

# 整个工程最低 iOS 17（小组件用 AppIntent 配置）
project.build_configurations.each { |c| c.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = DEPLOYMENT }
runner.build_configurations.each do |c|
  c.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = DEPLOYMENT
  c.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
  c.build_settings['TARGETED_DEVICE_FAMILY'] = '1,2'
end

runner_group = project.main_group.find_subpath('Runner', false)
%w[KomariNative.swift Runner.entitlements].each do |name|
  next if runner_group.files.any? { |f| f.path == name }
  ref = runner_group.new_reference(name)
  runner.source_build_phase.add_file_reference(ref) if name.end_with?('.swift')
end

widget = project.targets.find { |t| t.name == WIDGET }
unless widget
  widget = project.new_target(:app_extension, WIDGET, :ios, DEPLOYMENT, nil, :swift)
end

group = project.main_group.find_subpath(WIDGET, false) || project.main_group.new_group(WIDGET, WIDGET)
widget_dir = File.join(ROOT, 'ios', WIDGET)
Dir.glob(File.join(widget_dir, '**', '*')).sort.each do |path|
  next if File.directory?(path)
  rel = path.sub(widget_dir + '/', '')
  next if group.recursive_children.any? { |c| c.respond_to?(:real_path) && c.real_path.to_s == path }
  parent = group
  File.dirname(rel).split('/').reject { |p| p == '.' }.each do |dir|
    parent = parent.children.find { |c| c.display_name == dir && c.is_a?(Xcodeproj::Project::Object::PBXGroup) } || parent.new_group(dir, dir)
  end
  ref = parent.new_reference(File.basename(path))
  case File.extname(path)
  when '.swift' then widget.source_build_phase.add_file_reference(ref, true)
  when '.xcstrings' then widget.resources_build_phase.add_file_reference(ref, true)
  end
end

%w[WidgetKit SwiftUI].each do |fw|
  next if widget.frameworks_build_phase.files_references.any? { |f| f.path&.include?("#{fw}.framework") }
  widget.add_system_framework(fw)
end

# Flutter 工程有 Debug / Release / Profile 三个配置，小组件也要有
runner.build_configurations.map(&:name).each do |name|
  next if widget.build_configurations.any? { |c| c.name == name }
  widget.add_build_configuration(name, name == 'Debug' ? :debug : :release)
end

generated = project.files.find { |f| f.path == 'Flutter/Generated.xcconfig' }
widget.build_configurations.each do |c|
  c.base_configuration_reference = generated if generated
  s = c.build_settings
  s['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.wugan666.komari.widget'
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'
  s['INFOPLIST_FILE'] = "#{WIDGET}/Info.plist"
  s['CODE_SIGN_ENTITLEMENTS'] = "#{WIDGET}/#{WIDGET}.entitlements"
  s['CODE_SIGN_STYLE'] = 'Automatic'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = DEPLOYMENT
  s['TARGETED_DEVICE_FAMILY'] = '1,2'
  s['SWIFT_VERSION'] = '5.0'
  s['SKIP_INSTALL'] = 'YES'
  s['GENERATE_INFOPLIST_FILE'] = 'NO'
  s['SWIFT_EMIT_LOC_STRINGS'] = 'YES'
  s['LOCALIZATION_PREFERS_STRING_CATALOGS'] = 'YES'
  s['LD_RUNPATH_SEARCH_PATHS'] = ['$(inherited)', '@executable_path/Frameworks', '@executable_path/../../Frameworks']
  s['ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME'] = ''
  s['ASSETCATALOG_COMPILER_WIDGET_BACKGROUND_COLOR_NAME'] = ''
end

runner.add_dependency(widget) unless runner.dependencies.any? { |d| d.target == widget }

# 嵌入小组件：放在 Thin Binary 脚本之前，避免 Xcode 报构建循环
embed = runner.copy_files_build_phases.find { |p| p.name == 'Embed Foundation Extensions' }
unless embed
  embed = runner.new_copy_files_build_phase('Embed Foundation Extensions')
  embed.symbol_dst_subfolder_spec = :plug_ins
end
unless embed.files_references.include?(widget.product_reference)
  bf = embed.add_file_reference(widget.product_reference, true)
  bf.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
end
thin = runner.build_phases.find { |p| p.respond_to?(:name) && p.name == 'Thin Binary' }
if thin
  runner.build_phases.delete(embed)
  runner.build_phases.insert(runner.build_phases.index(thin), embed)
end

project.save
puts "ok: #{runner.build_phases.map { |p| p.display_name }.join(' > ')}"
