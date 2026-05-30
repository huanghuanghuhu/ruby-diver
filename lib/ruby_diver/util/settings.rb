require 'json'
require 'fileutils'

module RubyDiver
  module Util
    class Settings
      SETTINGS_DIR = File.expand_path('~/.rubydiver')
      SETTINGS_FILE = File.join(SETTINGS_DIR, 'settings.json')
      LOGS_DIR = File.join(SETTINGS_DIR, 'logs')

      def self.load
        return default_settings unless File.exist?(SETTINGS_FILE)
        
        begin
          data = JSON.parse(File.read(SETTINGS_FILE), symbolize_names: true)
          default_settings.merge(data)
        rescue
          default_settings
        end
      end

      def self.save(settings)
        FileUtils.mkdir_p(SETTINGS_DIR)
        File.write(SETTINGS_FILE, JSON.generate(settings))
      rescue => e
        puts "Warning: Could not save settings: #{e.message}"
      end

      def self.default_settings
        {
          source_path: "",
          destination_path: "",
          extensions: "jpg, png, pdf",
          preserve_structure: false,
          dry_run: true,
          move_mode: false,
          min_size_mb: 0,
          max_size_mb: 0,
          after_date: nil,
          before_date: nil,
          verify_hash: false,
          verify_date: false,
          archive_mode: false, # Persistent zip setting
          filename_pattern: "",
          language: system_language
        }
      end

      def self.system_language
        lang = ENV['LC_ALL'] || ENV['LC_MESSAGES'] || ENV['LANG'] || 'en'
        lang.to_s.downcase.start_with?('zh') ? "简体中文" : "English"
      end
    end
  end
end
