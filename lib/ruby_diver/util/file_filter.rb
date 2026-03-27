module RubyDiver
  module Util
    class FileFilter
      def initialize(config)
        @config = config
        compile_pattern
      end

      def match?(file_path, stats = nil)
        stats ||= File.stat(file_path)
        matches_size?(stats.size) && matches_date?(stats.mtime) && matches_pattern?(file_path)
      end

      private

      def compile_pattern
        @compiled_pattern = nil
        @pattern_is_regex = false
        return if @config.filename_pattern.nil? || @config.filename_pattern.empty?
        
        begin
          @compiled_pattern = Regexp.new(@config.filename_pattern, Regexp::IGNORECASE)
          @pattern_is_regex = true
        rescue RegexpError
          @compiled_pattern = @config.filename_pattern.downcase
          @pattern_is_regex = false
        end
      end

      def matches_pattern?(file_path)
        return true if @compiled_pattern.nil?

        filename = File.basename(file_path)
        if @pattern_is_regex
          filename =~ @compiled_pattern
        else
          filename.downcase.include?(@compiled_pattern)
        end
      end

      def matches_size?(size)
        return false if @config.min_size && size < @config.min_size
        return false if @config.max_size_present? && size > @config.max_size
        true
      end

      def matches_date?(mtime)
        return true unless @config.verify_date
        file_time = mtime.is_a?(Time) ? mtime : Time.at(mtime)
        return false if @config.after_date && file_time < @config.after_date
        return false if @config.before_date && file_time > @config.before_date
        true
      end
    end
  end
end
