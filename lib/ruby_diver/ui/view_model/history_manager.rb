module RubyDiver
  module UI
    class ViewModel
      module HistoryManager
        def update_history_stats(date_str)
          rows = @history_rows_by_date[date_str] || []
          total = rows.size
          extracted = rows.count { |r| r[3] == "Success" }
          skipped = rows.count { |r| r[3] == "Skipped" }
          errors = rows.count { |r| r[3] == "Error" }
          
          sync_ui do
            self.stat_total_text = t(:stat_total_logged).gsub('%{count}', total.to_s)
            self.stat_extracted_text = t(:stat_extracted).gsub('%{count}', extracted.to_s)
            self.stat_skipped_text = t(:stat_skipped).gsub('%{count}', skipped.to_s)
            self.stat_errors_text = t(:stat_errors).gsub('%{count}', errors.to_s)
          end
        end

        def add_log_entry(icon, filename, size, modified, result)
          sync_ui do
            now = Time.now
            date_str = now.strftime('%Y-%m-%d')
            time_str = now.strftime('%H:%M:%S')

            current_dates = self.history_dates || []
            unless current_dates.include?([date_str])
              self.history_dates = current_dates + [[date_str]]
              @history_rows_by_date[date_str] = []
            end

            @history_rows_by_date[date_str] << [time_str.to_s, icon.to_s, filename.to_s, result.to_s, size.to_s, modified.to_s]

            if @selected_date == date_str || @selected_date.nil?
              self.selected_date = date_str
              self.filtered_history_rows = @history_rows_by_date[date_str].dup
            end
          end
        end

        def load_history
          Thread.new do
            begin
              log_dir = File.expand_path('../../../../../logs', __FILE__)
              h_dates, rows_by_date = RubyDiver::Util::HistoryParser.parse_logs(log_dir)
              Glimmer::LibUI.queue_main do
                @history_rows_by_date = rows_by_date
                self.history_dates = h_dates
                if self.history_dates.any?
                  self.selected_date = self.history_dates.last.first
                  self.filtered_history_rows = @history_rows_by_date[self.selected_date]
                  update_history_stats(self.selected_date)
                else
                  self.filtered_history_rows = []
                  update_stats(total: 0, extracted: 0, skipped: 0, errors: 0)
                end
              end
            rescue => e
              Glimmer::LibUI.queue_main { set_status("Error loading history: #{e.message}") }
            end
          end
        end

        def clear_history
          self.history_dates = []
          @history_rows_by_date = {}
          self.filtered_history_rows = []
          self.selected_date = nil
          update_stats(total: 0, extracted: 0, skipped: 0, errors: 0)
          log_dir = File.expand_path('../../../../logs', __FILE__)
          Dir.glob(File.join(log_dir, 'extract_audit_*.log')).each { |f| File.delete(f) rescue nil }
        end
      end
    end
  end
end
