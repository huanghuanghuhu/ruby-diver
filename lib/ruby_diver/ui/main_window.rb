require 'glimmer-dsl-libui'
require 'ruby_diver/ui/view_model'
require 'ruby_diver/ui/view/extraction_view'
require 'ruby_diver/ui/view/history_view'
require 'ruby_diver/ui/view/settings_view'
require 'ruby_diver/util/config'

module RubyDiver
  module UI
    class MainWindow
      include Glimmer::LibUI::Application

      before_body do
        @model = ViewModel.new
      end

      body {
        # Menus MUST be created before the window in LibUI
        build_menu

        defaults = RubyDiver::Util::Config.defaults
        width = defaults.dig(:ui, :main_window, :width) || 800
        height = defaults.dig(:ui, :main_window, :height) || 600
        
        @main_window = window(@model.t(:title), width, height) {
          vertical_box {
            padded true
            tab {
              tab_item(@model.t(:tab_extraction)) {
                extraction_view(model: @model)
              }
              tab_item(@model.t(:tab_history)) {
                history_view(model: @model)
              }
            }
          }
        }

        # Use a timer instead of immediate queue_main to defer history loading
        # This prevents the initial macOS event loop from starving during window mapping
        Glimmer::LibUI.timer(0.2) do
          @model.load_history
          false # run once
        end

        # IMPORTANT: The window MUST be the last expression in the body block
        @main_window
      }

      private

      def build_menu
        menu {
          about_menu_item {
            on_clicked do
              msg_box(@model.t(:about_title), @model.t(:about_body))
            end
          }
          preferences_menu_item {
            on_clicked do
              # In Glimmer DSL for LibUI, calling a CustomControl keyword 
              # inside an event listener will instantiate it.
              # Since SettingsView's body root is a window, it will show up.
              settings_view(model: @model)
            end
          }
          quit_menu_item
        }
      end
    end
  end
end
