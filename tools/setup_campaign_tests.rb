# Builds an isolated test harness without changing the game's signing or project targets.
require 'xcodeproj'
require 'fileutils'
root = File.expand_path('..', __dir__)
out = ARGV[0] || '/tmp/choplifter-campaign-tests'
FileUtils.mkdir_p(out)
FileUtils.cp_r("#{root}/ChopLifter.xcodeproj", out)
p = Xcodeproj::Project.open("#{out}/ChopLifter.xcodeproj")
app = p.targets.first
p.main_group.groups.find { |g| g.path == 'ChopLifter' }.path = "#{root}/ChopLifter"
app.build_configurations.each do |c|
 c.build_settings['INFOPLIST_FILE'] = "#{root}/ChopLifter/Info.plist"
 c.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.choplifter.campaigntests'
 c.build_settings['ENABLE_TESTABILITY'] = 'YES'
end
t = p.new_target(:unit_test_bundle, 'CampaignTests', :tvos, '17.0')
t.add_dependency(app)
t.build_configurations.each do |c|
 c.build_settings['SWIFT_VERSION'] = '5.0'
 c.build_settings['PRODUCT_NAME'] = '$(TARGET_NAME)'
 c.build_settings['GENERATE_INFOPLIST_FILE'] = 'YES'
 c.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = 'com.choplifter.campaigntests.tests'
 c.build_settings['TEST_HOST'] = '$(BUILT_PRODUCTS_DIR)/ChopLifter.app/ChopLifter'
 c.build_settings['BUNDLE_LOADER'] = '$(TEST_HOST)'
end
t.add_file_references([p.main_group.new_file("#{root}/Tests/CampaignTests.swift")])
p.save
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(app); scheme.add_build_target(t); scheme.add_test_target(t); scheme.set_launch_target(app)
scheme.save_as(p.path, 'CampaignValidation', true)
puts p.path
