module RubyDiver
  module Util
    class Formatter
      def self.format_bytes(bytes)
        return "0 B" if bytes.nil? || bytes == 0
        
        if bytes >= 1024**3
          "%.2f GB" % (bytes.to_f / 1024**3)
        elsif bytes >= 1024**2
          "%.2f MB" % (bytes.to_f / 1024**2)
        elsif bytes >= 1024
          "%.2f KB" % (bytes.to_f / 1024)
        else
          "#{bytes} B"
        end
      end

      def self.format_time(time)
        return "" unless time.respond_to?(:strftime)
        time.strftime('%Y-%m-%d %H:%M')
      end

      def self.file_stats(path)
        return ["?", "?"] unless File.exist?(path)

        begin
          stat = File.stat(path)
          [format_bytes(stat.size), format_time(stat.mtime)]
        rescue
          ["?", "?"]
        end
      end
    end
  end
end
