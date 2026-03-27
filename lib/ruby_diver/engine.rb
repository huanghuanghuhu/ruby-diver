require 'fileutils'
require 'pathname'
require 'digest'
require 'zip'
require 'ruby_diver/util/conflict_resolver'
require 'ruby_diver/util/audit_logger'
require 'ruby_diver/util/job_config'
require 'ruby_diver/util/file_filter'
require 'ruby_diver/util/extractor/copy'
require 'ruby_diver/util/extractor/move'
require 'ruby_diver/util/extractor/zip'

module RubyDiver
  class Engine
    attr_reader :config, :logger, :extractor
    attr_accessor :cancel_requested

    def initialize(source_dir_or_config, destination_dir = nil, extensions_str = nil, options = {})
      @cancel_requested = false
      if source_dir_or_config.is_a?(Util::JobConfig)
        @config = source_dir_or_config
      else
        @config = Util::JobConfig.new(
          source_dir: source_dir_or_config,
          destination_dir: destination_dir,
          extensions_str: extensions_str,
          **options
        )
      end
      
      @filter = Util::FileFilter.new(@config)
      @logger = Util::AuditLogger.new unless config.dry_run
      @extractor = select_extractor
    end

    def source_dir; config.source_dir; end
    def destination_dir; config.destination_dir; end
    def extensions; config.extensions; end
    def processed_targets; extractor.processed_targets; end

    def pre_scan
      ext_pattern = extensions.empty? ? "*" : "*{#{extensions.join(',')}}"
      pattern = File.join(source_dir, "**", ext_pattern)

      # Combine CASEFOLD and DOTMATCH to find all files including hidden ones
      all_files = Dir.glob(pattern, File::FNM_CASEFOLD | File::FNM_DOTMATCH).reject { |p| File.directory?(p) }

      # Ignore files already in the destination if destination is inside source
      dest_path_expanded = File.expand_path(destination_dir)
      # Ensure prefix ends with a separator to avoid partial name matches (e.g., /output vs /output_backup)
      dest_prefix = dest_path_expanded.end_with?(File::SEPARATOR) ? dest_path_expanded : "#{dest_path_expanded}#{File::SEPARATOR}"
      
      all_files.select do |file_path|
        # Avoid redundant path expansion inside select
        expanded_file_path = File.expand_path(file_path)
        
        # Always skip if file is inside destination_dir to maintain consistency across modes
        next false if expanded_file_path.start_with?(dest_prefix)

        stats = File.stat(file_path)
        @filter.match?(file_path, stats)
      end.sort_by { |p| p.count(File::SEPARATOR) }
    end

    def run(&block)
      files_to_process = pre_scan
      begin
        @extractor.run(files_to_process, self, &block)
      ensure
        @logger&.close
      end
    end

    private

    def select_extractor
      if config.archive_mode
        Util::Extractor::Zip.new(config, @logger)
      elsif config.move_mode
        Util::Extractor::Move.new(config, @logger)
      else
        Util::Extractor::Copy.new(config, @logger)
      end
    end
  end
end
