require 'yaml'

module RubyDiver
  module Util
    class I18n
      LANGUAGES = ["English", "简体中文"]
      
      LANGUAGE_MAP = {
        "English" => :en,
        "简体中文" => :zh_cn
      }

      def self.translations
        @translations ||= load_translations
      end

      def self.load_translations
        trans = {}
        LANGUAGE_MAP.each do |display_name, locale_code|
          file_path = File.expand_path("../../../../config/locales/#{locale_code}.yml", __FILE__)
          if File.exist?(file_path)
            data = YAML.load_file(file_path)
            trans[display_name] = data[locale_code.to_s].transform_keys(&:to_sym)
          end
        end
        trans
      end

      def self.t(language, key)
        translations[language] && translations[language][key] ? translations[language][key] : key.to_s
      end
    end
  end
end
