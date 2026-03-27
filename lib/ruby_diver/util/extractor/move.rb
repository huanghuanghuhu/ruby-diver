require 'ruby_diver/util/extractor/base'

module RubyDiver
  module Util
    module Extractor
      class Move < Base
        protected

        def perform_extraction(source, target)
          FileUtils.mkdir_p(File.dirname(target))
          FileUtils.cp(source, target)
          
          if File.size(source) == File.size(target)
            FileUtils.rm(source)
            write_audit("MOVED: #{source} -> #{target}", source)
          else
            raise "Integrity check failed for #{source}."
          end
        end
      end
    end
  end
end
