require 'glimmer-dsl-libui'

module RubyDiver
  module UI
    module View
      class HistoryView
        include Glimmer::LibUI::CustomControl

        options :model

        def t(key)
          RubyDiver::Util::I18n.t(model.language, key)
        end

        body {
          vertical_box {
            padded true

            # Top: Summary section
            horizontal_box {
              stretchy false
              group(t(:summary)) {
                horizontal_box {
                  label { text <=> [model, :stat_total_text] }
                  label(' | ')
                  label { text <=> [model, :stat_extracted_text] }
                  label { text <=> [model, :stat_skipped_text] }
                  label { text <=> [model, :stat_errors_text] }
                }
              }
            }

            # Bottom: Dates list and Data table
            grid {
              padded true

              # Left side: Date selection list
              vertical_box {
                left 0; top 0; hexpand false; halign :fill
                padded true
                label(t(:history_dates)) { stretchy false }
                table {
                  text_column(t(:table_date))
                  cell_rows <=> [model, :history_dates]
                  on_row_clicked do |t, row|
                    Glimmer::LibUI.queue_main do
                      if row && row >= 0 && row < model.history_dates.size
                        date_str = model.history_dates[row].first
                        if model.selected_date != date_str
                          model.selected_date = date_str
                          model.filtered_history_rows = model.history_rows_by_date[date_str] || []
                          model.update_history_stats(date_str)
                        end
                      end
                    end
                  end
                }
              }

              # Right side: Detail view and stats
              vertical_box {
                left 1; top 0; hexpand true; halign :fill
                padded true
                
                # Data table
                table {
                  text_column(t(:table_time))
                  text_column(t(:table_action))
                  text_column(t(:table_file))
                  text_column(t(:table_result))
                  text_column(t(:table_size))
                  text_column(t(:table_modified))
                  cell_rows <=> [model, :filtered_history_rows]
                }

                # Action buttons
                horizontal_box {
                  stretchy false
                  button(t(:clear_log)) {
                    on_clicked { model.clear_history }
                  }
                  button(t(:open_logs)) { 
                    on_clicked { 
                      log_dir = File.expand_path('../../../../../logs', __FILE__)
                      RubyDiver::Util::Disk.open_in_explorer(log_dir)
                    }
                  }
                }
              }
            }
          }
        }
      end
    end
  end
end
