require 'digest'
require 'pathname'

module RubyDiver
  module Util
    class ConflictResolver
      # Resolves filename collisions relative to source_root.
      # @param source_path [String] The full path to the source file.
      # @param destination_dir [String] The target directory (used for File.exist? checks).
      # @param source_root [String] The base directory being scanned.
      # @param session_targets [Array<String>] List of targets already planned in this session.
      # @param check_disk [Boolean] Whether to check if the file exists on the physical disk.
      def self.resolve(source_path, destination_dir, source_root, session_targets = [], check_disk = true)
        filename = File.basename(source_path)
        
        # We check collisions against the full path if checking disk, 
        # otherwise we just check against the relative names in session_targets.
        target_context = File.join(destination_dir, filename)

        return filename unless collision?(target_context, session_targets, check_disk)

        begin
          relative_path = Pathname.new(source_path).relative_path_from(Pathname.new(source_root))
          path_parts = relative_path.to_s.split(File::SEPARATOR)
        rescue ArgumentError
          path_parts = source_path.split(File::SEPARATOR)
        end
        
        # Try prepending parent folders (e.g., folder1_file.txt)
        # Limit to 3 levels of depth to avoid extremely long filenames
        max_depth = [path_parts.size, 4].min
        (2..max_depth).each do |depth|
          parent_context = path_parts.slice(-depth, depth - 1).join('_')
          new_filename = "#{parent_context}_#{filename}"
          new_target_context = File.join(destination_dir, new_filename)

          return new_filename unless collision?(new_target_context, session_targets, check_disk)
        end

        # Absolute fallback: hash
        short_hash = Digest::MD5.hexdigest(source_path)[0..7]
        "#{short_hash}_#{filename}"
      end

      def self.collision?(path, session_targets, check_disk)
        (check_disk && File.exist?(path)) || session_targets.include?(path)
      end
    end
  end
end
