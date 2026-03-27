module RubyDiver
  module UI
    class ViewModel
      module Validator
        def validate_inputs(parent_window)
          if source_path.empty? || !Dir.exist?(source_path)
            msg_box_error('Error', 'Invalid source directory.')
            return false
          end
          if destination_path.empty?
            msg_box_error('Error', 'Invalid destination path.')
            return false
          end
          if File.expand_path(source_path) == File.expand_path(destination_path) && !archive_mode
            msg_box_error('Error', 'Source and Target directories cannot be the same.')
            return false
          end
          true
        end
      end
    end
  end
end
