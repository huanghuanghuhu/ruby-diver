require 'rspec/core/rake_task'

# Default task is running tests
task default: :spec

RSpec::Core::RakeTask.new(:spec) do |t|
  t.pattern = 'spec/**/*_spec.rb'
end

namespace :package do
  desc "Package application for macOS (.app & .dmg)"
  task :macos do
    puts "🍏 Triggering macOS build script..."
    sh "chmod +x package/macos/build.sh"
    Bundler.with_unbundled_env do
      sh "./package/macos/build.sh"
    end
  end

  desc "Instructions for packaging on Windows"
  task :windows do
    puts "🪟 Windows packaging should be executed directly on a Windows platform."
    puts "Run the following command in PowerShell:"
    puts "  PowerShell -ExecutionPolicy Bypass -File package\\windows\\build.ps1"
  end
end
