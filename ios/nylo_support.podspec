#
# The Nylo Support plugin for iOS.
#
Pod::Spec.new do |s|
  s.name             = 'nylo_support'
  s.version          = '0.0.1'
  s.summary          = 'The Nylo Support plugin for iOS.'
  s.description      = 'Provides native iOS integrations for Flutter apps using the Nylo framework.'
  s.homepage         = 'https://nylo.dev'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Nylo' => 'https://nylo.dev' }
  s.source           = { :path => '.' }
  s.source_files = 'nylo_support/Sources/nylo_support/**/*.swift'
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain an i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
end
