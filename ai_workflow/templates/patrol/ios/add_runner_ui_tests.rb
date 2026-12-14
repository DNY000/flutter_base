#!/usr/bin/env ruby
# frozen_string_literal: true

# Thêm target UI test `RunnerUITests` cho Patrol vào ios/Runner.xcodeproj – thay cho các bước bấm tay trong Xcode
# (File → New → Target → UI Testing Bundle). Dựa trên cấu hình mẫu chính thức của Patrol (dev/e2e_app trong leancodepl/patrol).
#
#   ruby add_runner_ui_tests.rb [đường/dẫn/ios] [--scheme Runner]
#
# Làm gì (idempotent – chạy lại thì báo "đã có" và thoát 0; target thiếu PRODUCT_NAME do bản cũ được tự sửa):
#   1. Tạo target bundle.ui-testing `RunnerUITests` phụ thuộc target `Runner`, TEST_TARGET_NAME=Runner, deployment target = của Runner
#   2. Thêm file ios/RunnerUITests/RunnerUITests.m (nếu chưa có thì tạo từ mẫu) vào Sources
#   3. Thêm 2 Run Script phase của Flutter: `xcode_backend build` (trước Sources) và `xcode_backend embed_and_thin` (sau Frameworks)
#   4. Dùng cùng Debug/Release/Profile.xcconfig của Runner (có FLUTTER_ROOT cho script ở bước 3)
#   5. Đưa RunnerUITests vào phần Test của scheme chia sẻ (xcshareddata/xcschemes/Runner.xcscheme)
# KHÔNG làm: sửa Podfile (cần thêm khối `target 'RunnerUITests'` – xem references/tool-patrol.md) và chạy `pod install`.
# Cần gem `xcodeproj` (có sẵn cùng CocoaPods). Luôn xem `git diff ios/` trước khi commit.

require 'fileutils'
require 'xcodeproj'

scheme_name = 'Runner'
args = ARGV.dup
if (i = args.index('--scheme'))
  scheme_name = args[i + 1] or abort('--scheme cần tên')
  args.slice!(i, 2)
end
ios_dir = File.expand_path(args.first || 'ios')
project_path = File.join(ios_dir, 'Runner.xcodeproj')
abort("Không thấy #{project_path}") unless File.directory?(project_path)

project = Xcodeproj::Project.open(project_path)
runner = project.targets.find { |t| t.name == 'Runner' } or abort('Không có target Runner')
existing = project.targets.find { |t| t.name == 'RunnerUITests' }
if existing
  # Tự sửa target tạo bằng bản script cũ (thiếu PRODUCT_NAME → xcodebuild lỗi "Multiple commands produce '.xctest'")
  repaired = false
  existing.build_configurations.each do |cfg|
    next if cfg.build_settings['PRODUCT_NAME']

    cfg.build_settings['PRODUCT_NAME'] = '$(TARGET_NAME)'
    repaired = true
  end
  if repaired
    project.save
    puts 'Target RunnerUITests đã có – đã bổ sung PRODUCT_NAME còn thiếu.'
  else
    puts 'Target RunnerUITests đã có – không làm gì.'
  end
  exit 0
end

deployment = runner.build_configurations.first.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] ||
             project.build_configurations.first.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] || '13.0'
runner_bundle = runner.build_configurations.first.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] || 'com.example.app'

# 2. file nguồn
m_dir = File.join(ios_dir, 'RunnerUITests')
m_path = File.join(m_dir, 'RunnerUITests.m')
unless File.exist?(m_path)
  FileUtils.mkdir_p(m_dir)
  File.write(m_path, <<~OBJC)
    @import XCTest;
    @import patrol;
    @import ObjectiveC.runtime;

    PATROL_INTEGRATION_TEST_IOS_RUNNER(RunnerUITests)
  OBJC
  puts "tạo #{m_path}"
end

# 1. target
target = project.new_target(:ui_test_bundle, 'RunnerUITests', :ios, deployment)
target.add_dependency(runner)
group = project.main_group.new_group('RunnerUITests', 'RunnerUITests')
ref = group.new_file('RunnerUITests.m')
target.source_build_phase.add_file_reference(ref)

# 4. build configuration: cùng xcconfig với Runner theo từng cấu hình (Debug/Release/Profile)
target.build_configurations.each do |cfg|
  runner_cfg = runner.build_configurations.find { |c| c.name == cfg.name }
  cfg.base_configuration_reference = runner_cfg.base_configuration_reference if runner_cfg
  s = cfg.build_settings
  s['PRODUCT_NAME'] = '$(TARGET_NAME)'     # thiếu thì tên sản phẩm rỗng → "Multiple commands produce '.xctest'"
  s['PRODUCT_BUNDLE_IDENTIFIER'] = "#{runner_bundle}.RunnerUITests"
  s['TEST_TARGET_NAME'] = 'Runner'
  s['GENERATE_INFOPLIST_FILE'] = 'YES'
  s['IPHONEOS_DEPLOYMENT_TARGET'] = deployment
  s['TARGETED_DEVICE_FAMILY'] = '1,2'
  s['CODE_SIGN_STYLE'] = 'Automatic'
  s['MARKETING_VERSION'] = '1.0'
  s['CURRENT_PROJECT_VERSION'] = '1'
  s['CLANG_ENABLE_OBJC_ARC'] = 'YES'
end

# 3. Run Script của Flutter
def flutter_phase(target, name, command)
  phase = target.new_shell_script_build_phase(name)
  phase.shell_script = "/bin/sh \"$FLUTTER_ROOT/packages/flutter_tools/bin/xcode_backend.sh\" #{command}\n"
  phase
end

build_phase = flutter_phase(target, 'xcode_backend build', 'build')
embed_phase = flutter_phase(target, 'xcode_backend embed_and_thin', 'embed_and_thin')
target.build_phases.delete(build_phase)
target.build_phases.delete(embed_phase)
target.build_phases.insert(target.build_phases.index(target.source_build_phase), build_phase)      # trước Sources
target.build_phases.insert(target.build_phases.index(target.frameworks_build_phase) + 1, embed_phase)  # sau Frameworks

project.save
puts 'đã thêm target RunnerUITests vào Runner.xcodeproj'

# 5. scheme chia sẻ
scheme_path = File.join(project_path, 'xcshareddata', 'xcschemes', "#{scheme_name}.xcscheme")
if File.exist?(scheme_path)
  scheme = Xcodeproj::XCScheme.new(scheme_path)
  scheme.add_test_target(target)
  scheme.save!
  puts "đã thêm RunnerUITests vào phần Test của scheme #{scheme_name}"
else
  warn "Không thấy scheme chia sẻ #{scheme_path} – mở Xcode một lần để tạo hoặc tạo scheme `#{scheme_name}` ở dạng Shared, rồi chạy lại với --scheme"
end
puts <<~NEXT
  Tiếp: thêm vào ios/Podfile (trong khối target 'Runner'):
    target 'RunnerUITests' do
      inherit! :complete
    end
  rồi chạy `pod install --repo-update` trong thư mục ios (xem references/tool-patrol.md).
NEXT
