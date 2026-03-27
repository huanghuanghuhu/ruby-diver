require 'ruby_diver/util/extractor/base'
require 'zip'

module RubyDiver
  module Util
    module Extractor
      class Zip < Base
        def run(files, engine, &block)
          zip_path = config.zip_path
          FileUtils.mkdir_p(File.dirname(zip_path))
          
          File.delete(zip_path) if File.exist?(zip_path)

          ::Zip::File.open(zip_path, create: true) do |zipfile|
            @current_zipfile = zipfile
            super # This calls Base#run which iterates over files and calls process_file
          end
        ensure
          @current_zipfile = nil
        end

        protected

        def prepare_destination
          # No-op as we manage the zip file lifecycle in #run
        end

        def perform_extraction(source, target)
          # We need the relative name for the zip entry
          target_name = calculate_target_name(source)
          
          @current_zipfile.add(target_name, source)
          
          if config.move_mode
            FileUtils.rm(source)
            write_audit("MOVED TO ZIP: #{source} -> #{target_name}", source)
          else
            write_audit("ARCHIVED: #{source} -> #{target_name}", source)
          end
        end
      end
    end
  end
end
