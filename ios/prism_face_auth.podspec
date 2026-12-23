Pod::Spec.new do |s|
  s.name = 'prism_face_auth'
  s.version = '3.3.0'
  s.summary = 'Face ID for iPhone with an animated Flutter dialog.'
  s.homepage = 'https://github.com/Siggmond/prism_face_auth'
  s.license = { :type => 'MIT', :file => '../LICENSE' }
  s.author = 'Siggmond'
  s.source = { :path => '.' }
  s.source_files = 'prism_face_auth/Sources/prism_face_auth/*.swift'
  s.dependency 'Flutter'
  s.platform = :ios, '13.0'
  s.frameworks = 'LocalAuthentication'
  s.swift_version = '5.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
end
