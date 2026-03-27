module RubyDiver
  module UI
    class ViewModel
      module SettingsManager
        def load_settings
          settings = RubyDiver::Util::Settings.load
          @source_path = settings[:source_path] || ""
          @destination_path = settings[:destination_path] || ""
          @extensions = settings[:extensions] || "jpg, png"
          @preserve_structure = settings[:preserve_structure]
          @dry_run = settings[:dry_run]
          @move_mode = settings[:move_mode]
          @verify_hash = settings[:verify_hash]
          @verify_date = settings[:verify_date]
          @archive_mode = settings[:archive_mode]
          @filename_pattern = settings[:filename_pattern] || ""
          @language = settings[:language] || "English"
          @min_size_mb = settings[:min_size_mb] || 0
          @max_size_mb = settings[:max_size_mb] || 0
          
          initial_after = settings[:after_date] ? Time.parse(settings[:after_date]) : Time.now
          initial_before = settings[:before_date] ? Time.parse(settings[:before_date]) : Time.now
          @after_date = time_to_hash(initial_after)
          @before_date = time_to_hash(initial_before)
        end

        def save_current_settings
          RubyDiver::Util::Settings.save({
            source_path: source_path,
            destination_path: destination_path,
            extensions: extensions,
            preserve_structure: preserve_structure,
            dry_run: dry_run,
            move_mode: move_mode,
            verify_hash: verify_hash,
            verify_date: verify_date,
            archive_mode: archive_mode,
            filename_pattern: filename_pattern,
            language: language,
            min_size_mb: min_size_mb,
            max_size_mb: max_size_mb,
            after_date: hash_to_time(after_date).to_s,
            before_date: hash_to_time(before_date).to_s
          })
        end
      end
    end
  end
end
