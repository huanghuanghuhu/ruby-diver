module RubyDiver
  module Util
    class HistoryParser
      def self.parse_logs(log_dir)
        rows_by_date = {}
        h_dates = []
        
        return [h_dates, rows_by_date] unless Dir.exist?(log_dir)

        Dir.glob(File.join(log_dir, 'extract_audit_*.log')).sort.each do |file|
          filename = File.basename(file)
          date_str = nil
          if filename =~ /extract_audit_(\d{4})(\d{2})(\d{2})_/
            date_str = "#{$1}-#{$2}-#{$3}"
            unless h_dates.include?([date_str])
              h_dates << [date_str]
              rows_by_date[date_str] = []
            end
          end

          next unless date_str

          File.foreach(file) do |line|
            if line =~ /^\[(\d{2}:\d{2}:\d{2})\] (.*?): (.*?)((?: \| Size: .*?)?)$/
              time_str = $1
              action_raw = $2
              details = $3
              stats_raw = $4

              icon = "ℹ️ INFO"
              result = "Unknown"
              if action_raw.include?('COPIED') || action_raw.include?('MOVED') || action_raw.include?('ARCHIVED')
                icon = "✅ OK"
                result = "Success"
              elsif action_raw.include?('SKIPPED')
                icon = "⏭️ SKIP"
                result = "Skipped"
              elsif action_raw.include?('ERROR')
                icon = "❌ ERR"
                result = "Error"
              end

              source = details.split(' -> ').first
              source = source.split(' - ').first if action_raw.include?('ERROR')
              fname = File.basename(source.strip)

              size_str = "?"
              mod_str = "?"
              if stats_raw =~ /\| Size: (.*?) \| Mod: (.*?)$/
                size_str = $1
                mod_str = $2
              end

              rows_by_date[date_str] << [time_str, icon, fname, result, size_str, mod_str]
            end
          end
        end

        [h_dates, rows_by_date]
      end
    end
  end
end
