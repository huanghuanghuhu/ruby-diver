require 'glimmer-dsl-libui'

module RubyDiver
  module UI
    module View
      class ExtractionView
        include Glimmer::LibUI::CustomControl

        options :model

        def t(key)
          RubyDiver::Util::I18n.t(model.language, key)
        end

        body {
          vertical_box {
            group(t(:step1)) {
              stretchy false
              grid {
                padded false
                label(t(:source)) { left 0; top 0 }
                entry { left 1; top 0; hexpand true; halign :fill; text <=> [model, :source_path] }
                button(t(:browse), stretchy: false) {
                  left 2; top 0
                  on_clicked {
                    path = open_folder(window_proxy)
                    model.source_path = path if path
                  }
                }
                label(t(:target)) { left 0; top 1 }
                entry { left 1; top 1; hexpand true; halign :fill; text <=> [model, :destination_path] }
                button(t(:browse), stretchy: false) {
                  left 2; top 1
                  on_clicked {
                    path = open_folder(window_proxy)
                    model.destination_path = path if path
                  }
                }
              }
            }

            group(t(:step2)) {
              stretchy false
              horizontal_box {
                padded true
                group(t(:types), stretchy: false) {
                  vertical_box {
                    label(t(:presets), stretchy: false)
                    combobox {
                      presets = RubyDiver::Util::Config.presets || {}
                      items presets.keys.map { |k| t(k) }
                      selected 0
                      on_selected do |c|
                        preset_value = presets.values[c.selected]
                        if preset_value
                          @custom_exts_memory = model.extensions unless presets.values.include?(model.extensions)
                          model.extensions = preset_value
                        else
                          model.extensions = @custom_exts_memory || ""
                        end
                      end
                    }
                    label(t(:exts_hint), stretchy: false)
                    entry { text <=> [model, :extensions] }
                    label(t(:pattern_hint), stretchy: false)
                    entry { text <=> [model, :filename_pattern] }
                  }
                }

                group(t(:behavior), stretchy: false) {
                  vertical_box {
                    checkbox(t(:dry_run)) { checked <=> [model, :dry_run] }
                    checkbox(t(:move_mode)) { checked <=> [model, :move_mode] }
                    checkbox(t(:keep_folders)) { checked <=> [model, :preserve_structure] }
                    checkbox(t(:archive)) { checked <=> [model, :archive_mode] }
                  }
                }

                group(t(:filters), stretchy: false) {
                  vertical_box {
                    vertical_box {
                      stretchy false
                      checkbox(t(:skip_dupes)) { checked <=> [model, :verify_hash] }
                      checkbox(t(:date_filter)) { checked <=> [model, :verify_date] }
                    }
                    grid {
                      padded false
                      label(t(:min_mb)) { left 0; top 0 }
                      spinbox(0, 1000000) { left 1; top 0; value <=> [model, :min_size_mb] }
                      label(t(:max_mb)) { left 0; top 1 }
                      spinbox(0, 1000000) { left 1; top 1; value <=> [model, :max_size_mb] }
                      label(t(:after)) { left 0; top 2 }
                      date_picker { left 1; top 2; time <=> [model, :after_date] }
                      label(t(:before)) { left 0; top 3 }
                      date_picker { left 1; top 3; time <=> [model, :before_date] }
                    }
                  }
                }
              }
            }

            group(t(:step3)) {
              stretchy false
              horizontal_box {
                vertical_box {
                  stretchy true
                  progress_bar { value <=> [model, :progress_value] }
                  label { text <=> [model, :status_text] }
                }
                vertical_box {
                  stretchy true
                  label(t(:scan_result), stretchy: false)
                  label { text <=> [model, :scan_result_text] }
                  horizontal_box {
                    stretchy false
                    button(t(:start)) {
                      enabled <= [model, :can_execute, on_read: ->(val) { val && !model.is_running }]
                      on_clicked { model.run_execution(window_proxy) }
                    }
                    button(t(:stop)) {
                      enabled <=> [model, :is_running]
                      on_clicked { model.cancel_execution }
                    }
                  }
                }
              }
            }

            vertical_box { stretchy true }

            horizontal_box {
              stretchy false
              button(t(:pre_scan_btn)) { on_clicked { model.run_pre_scan(window_proxy) } }
              button(t(:open_target_btn)) { 
                on_clicked do
                  path_to_open = model.archive_mode ? File.dirname(model.destination_path) : model.destination_path
                  RubyDiver::Util::Disk.open_in_explorer(path_to_open)
                end
              }
            }
          }
        }
      end
    end
  end
end
