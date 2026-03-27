require 'ruby_diver/util/extractor/base'

module RubyDiver
  module Util
    module Extractor
      class Copy < Base
        protected

        def perform_extraction(source, target)
          FileUtils.mkdir_p(File.dirname(target))
          FileUtils.cp(source, target)
          write_audit("COPIED: #{source} -> #{target}", source)
        end
      end
    end
  end
end
