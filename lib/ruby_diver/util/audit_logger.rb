require 'fileutils'
require 'ruby_diver/util/formatter'
require 'ruby_diver/util/settings'

module RubyDiver
  module Util
    class AuditLogger
      attr_reader :log_path

      def initialize(log_dir = nil)
        @log_dir = log_dir || Settings::LOGS_DIR
        FileUtils.mkdir_p(@log_dir)
        @log_path = File.join(@log_dir, "extract_audit_#{Time.now.strftime('%Y%m%d_%H%M%S')}.log")
        @file = File.open(@log_path, 'a')
        @file.sync = true # Ensure it writes immediately
        init_log_file
      end

      def write(message, source_path = nil)
        return if @file.nil? || @file.closed?
        
        stat_str = ""
        if source_path && File.exist?(source_path)
          size_str, mtime_str = Formatter.file_stats(source_path)
          stat_str = " | Size: #{size_str} | Mod: #{mtime_str}"
        end

        @file.puts("[#{Time.now.strftime('%H:%M:%S')}] #{message}#{stat_str}") 
      rescue
        # Silently fail if logging has issues to avoid crashing the engine
      end

      def close
        @file.close if @file && !@file.closed?
      end

      private

      def init_log_file
        @file.puts("RubyDiver Extraction Audit Log\nStarted: #{Time.now}\n#{'-'*40}\n")
      end
    end
  end
end
