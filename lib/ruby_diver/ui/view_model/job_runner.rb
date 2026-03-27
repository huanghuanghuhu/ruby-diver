module RubyDiver
  module UI
    class ViewModel
      module JobRunner
        def run_pre_scan(parent_window)
          return unless validate_inputs(parent_window)
          save_current_settings
          self.can_execute = false
          self.scan_result_text = "Scanning..."
          set_status("Performing pre-scan...")
          set_progress(-1)
          Thread.new do
            begin
              engine = create_engine
              @files_to_process = engine.pre_scan
              total_size_bytes = @files_to_process.sum { |f| File.size(f) }
              formatted_size = RubyDiver::Util::Formatter.format_bytes(total_size_bytes)

              Glimmer::LibUI.queue_main do
                self.scan_result_text = t(:scan_result_found).gsub('%{count}', @files_to_process.size.to_s).gsub('%{size}', formatted_size)
                self.can_execute = @files_to_process.size > 0
                set_status(t(:status_scan_complete))
                set_progress(0)
                update_stats(total: @files_to_process.size)
              end
            rescue => e
              Glimmer::LibUI.queue_main do
                self.scan_result_text = t(:scan_result_failed)
                set_status(t(:status_scan_failed))
                msg_box_error('Error', e.message)
              end
            end
          end
        end

        def run_execution(parent_window)
          return unless @files_to_process && @files_to_process.size > 0
          
          unless dry_run
            required_bytes = @files_to_process.sum { |f| File.size(f) } rescue 0
            available_bytes = RubyDiver::Util::Disk.available_bytes(destination_path)
            
            if required_bytes > available_bytes
              msg = t(:disk_error_msg).gsub('%{available}', RubyDiver::Util::Formatter.format_bytes(available_bytes))
                                      .gsub('%{required}', RubyDiver::Util::Formatter.format_bytes(required_bytes))
              msg_box_error(t(:disk_error_title), msg)
              return
            end
          end

          self.can_execute = false
          self.is_running = true
          update_stats(total: @files_to_process.size, extracted: 0, skipped: 0, errors: 0)
          set_status(t(:status_starting))
          Thread.new do
            begin
              @engine = create_engine
              @engine.run do |info|
                Glimmer::LibUI.queue_main do
                  update_stats(total: info[:total])
                  percent = (info[:current_index].to_f / info[:total] * 100).to_i
                  self.progress_value = percent
                  self.status_text = t(:status_processing).gsub('%{current}', info[:current_index].to_s).gsub('%{total}', info[:total].to_s).gsub('%{percent}', percent.to_s)
                  
                  size_str, mtime_str = RubyDiver::Util::Formatter.file_stats(info[:source])

                  case info[:status]
                  when :simulated then add_log_entry("🔍 SIM", File.basename(info[:source]), size_str, mtime_str, "Would process")
                  when :completed
                    update_stats(extracted: @counts[:extracted] + 1)
                    add_log_entry("✅ OK", File.basename(info[:source]), size_str, mtime_str, "Success")
                  when :skipped
                    update_stats(skipped: @counts[:skipped] + 1)
                    add_log_entry("⏭️ SKIP", File.basename(info[:source]), size_str, mtime_str, "Skipped")
                  when :error
                    update_stats(errors: @counts[:errors] + 1)
                    add_log_entry("❌ ERR", File.basename(info[:source]), size_str, mtime_str, info[:message] || "Error")
                  when :cancelled
                    add_log_entry("🛑 STOP", File.basename(info[:source]), size_str, mtime_str, "Cancelled")
                    set_status(t(:status_cancelled))
                  end
                end
              end
              unless @engine.cancel_requested
                set_status(t(:status_finished))
                set_progress(100)
                Glimmer::LibUI.queue_main { msg_box('Done', 'Operation finished successfully.') }
              end
            rescue => e
              update_stats(errors: @counts[:errors] + 1)
              set_status(t(:status_error))
              set_progress(0)
              add_log_entry("❌ ERR", "System", "", "", e.message)
              Glimmer::LibUI.queue_main { msg_box_error('Error', e.message) }
            ensure
              Glimmer::LibUI.queue_main do
                self.is_running = false
                save_current_settings
              end
              @engine = nil
            end
          end
        end

        def cancel_execution
          @engine.cancel_requested = true if @engine
        end

        def create_engine
          engine_options = {
            preserve_structure: preserve_structure,
            dry_run: dry_run,
            move_mode: move_mode,
            verify_hash: verify_hash,
            verify_date: verify_date,
            archive_mode: archive_mode,
            filename_pattern: filename_pattern,
            min_size: min_size_mb * 1024 * 1024,
            max_size: max_size_mb > 0 ? max_size_mb * 1024 * 1024 : nil,
            after_date: hash_to_time(after_date),
            before_date: hash_to_time(before_date)
          }
          RubyDiver::Engine.new(source_path, destination_path, extensions, engine_options)
        end
      end
    end
  end
end
