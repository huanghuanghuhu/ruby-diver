require 'ruby_diver/engine'
require 'ruby_diver/util/settings'
require 'ruby_diver/util/i18n'
require 'ruby_diver/util/history_parser'
require 'ruby_diver/util/formatter'
require 'ruby_diver/util/disk'
require 'time'
require_relative 'view_model/util'
require_relative 'view_model/settings_manager'
require_relative 'view_model/validator'
require_relative 'view_model/job_runner'
require_relative 'view_model/history_manager'

module RubyDiver
  module UI
    class ViewModel
      include Glimmer
      include Util
      include SettingsManager
      include Validator
      include JobRunner
      include HistoryManager

      attr_accessor :source_path, :destination_path, :extensions, :preserve_structure, :dry_run, :move_mode, 
                    :status_text, :progress_value, :min_size_mb, :max_size_mb,
                    :after_date, :before_date, :verify_hash, :verify_date, :archive_mode,
                    :filename_pattern, :language,
                    :history_dates, :filtered_history_rows, :history_rows_by_date, 
                    :stat_total_text, :stat_extracted_text, :stat_skipped_text, :stat_errors_text,
                    :scan_result_text, :can_execute, :is_running, :selected_date

      def initialize
        load_settings
        
        @status_text = t(:status_ready)
        @progress_value = 0
        @scan_result_text = t(:scan_result_none)
        @can_execute = false
        @is_running = false
        @history_dates = []
        @filtered_history_rows = []
        @history_rows_by_date = {}
        @counts = { total: 0, extracted: 0, skipped: 0, errors: 0 }
        update_stats_texts
      end

      def update_stats(total: nil, extracted: nil, skipped: nil, errors: nil)
        @counts[:total] = total if total
        @counts[:extracted] = extracted if extracted
        @counts[:skipped] = skipped if skipped
        @counts[:errors] = errors if errors
        update_stats_texts
      end

      def update_stats_texts
        sync_ui do
          self.stat_total_text = t(:stat_total_found).gsub('%{count}', @counts[:total].to_s)
          self.stat_extracted_text = t(:stat_extracted).gsub('%{count}', @counts[:extracted].to_s)
          self.stat_skipped_text = t(:stat_skipped).gsub('%{count}', @counts[:skipped].to_s)
          self.stat_errors_text = t(:stat_errors).gsub('%{count}', @counts[:errors].to_s)
        end
      end
    end
  end
end
