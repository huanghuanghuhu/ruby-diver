require 'yaml'

module RubyDiver
  module Util
    class Config
      def self.presets
        @presets ||= load_yaml('presets.yml')[:presets]
      end

      def self.defaults
        @defaults ||= load_yaml('defaults.yml')
      end

      private

      def self.load_yaml(filename)
        file_path = File.expand_path("../../../../config/#{filename}", __FILE__)
        if File.exist?(file_path)
          YAML.load_file(file_path, symbolize_names: true)
        else
          {}
        end
      end
    end
  end
end
