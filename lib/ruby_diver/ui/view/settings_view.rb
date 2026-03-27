require 'glimmer-dsl-libui'

module RubyDiver
  module UI
    module View
      class SettingsView
        include Glimmer::LibUI::CustomControl

        options :model

        def t(key)
          RubyDiver::Util::I18n.t(model.language, key)
        end

        body {
          defaults = RubyDiver::Util::Config.defaults
          width = defaults.dig(:ui, :settings_window, :width) || 300
          height = defaults.dig(:ui, :settings_window, :height) || 150

          @settings_window = window(t(:lang_label), width, height) {
            vertical_box {
              padded true
              group(t(:lang_label)) {
                vertical_box {
                  combobox {
                    items RubyDiver::Util::I18n::LANGUAGES
                    selected RubyDiver::Util::I18n::LANGUAGES.index(model.language) || 0
                    on_selected do |c|
                      new_lang = RubyDiver::Util::I18n::LANGUAGES[c.selected]
                      if new_lang != model.language
                        model.language = new_lang
                        model.save_current_settings
                        msg_box('Language', 'Language changed. Please restart the app.')
                      end
                    end
                  }
                }
              }
              button('Close') {
                on_clicked do
                  @settings_window.destroy
                end
              }
            }
          }
          # Ensure the window is shown when the CustomControl is instantiated
          @settings_window.show
          @settings_window
        }
      end
    end
  end
end
