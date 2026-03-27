require 'fileutils'
require 'pathname'
require 'digest'
require 'ruby_diver/util/conflict_resolver'

module RubyDiver
  module Util
    module Extractor
      class Base
        attr_reader :config, :logger, :processed_targets

        def initialize(config, logger)
          @config = config
          @logger = logger
          @processed_targets = []
        end

        def run(files, engine, &block)
          prepare_destination
          
          files.each_with_index do |source_path, index|
            return if check_cancellation(engine, files, index, &block)
            process_file(source_path, index, files.size, &block)
          end
        end

        protected

        # Default: just ensure the directory exists
        def prepare_destination
          FileUtils.mkdir_p(config.destination_dir) unless config.dry_run
        end

        def process_file(source_path, index, total, &block)
          filename = File.basename(source_path)
          potential_target = File.join(config.destination_dir, filename)

          # 1. Skip if duplicate hash
          if !config.dry_run && config.verify_hash && duplicate_content?(source_path, potential_target)
            block.call(source: source_path, target: potential_target, current_index: index + 1, total: total, status: :skipped)
            write_audit("SKIPPED (Duplicate): #{source_path}", source_path)
            return
          end

          # 2. Calculate target name/path
          target_rel_path = calculate_target_name(source_path)
          target_path = File.join(config.destination_dir, target_rel_path)
          
          # 3. Skip if target is the same as source (avoid self-overwrite)
          # Note: Always skip destination folder, already handled in engine.pre_scan but good to have here as well
          if !config.archive_mode && File.expand_path(source_path) == File.expand_path(target_path)
            block.call(source: source_path, target: target_path, current_index: index + 1, total: total, status: :skipped)
            write_audit("SKIPPED (Same Location): #{source_path}", source_path)
            return
          end

          @processed_targets << target_path

          # 4. Report initial progress
          progress_info = {
            source: source_path,
            target: target_path,
            current_index: index + 1,
            total: total,
            status: config.dry_run ? :simulated : :pending
          }
          block.call(progress_info) if block_given?
          
          # 5. Perform the actual extraction (if not dry run)
          unless config.dry_run
            begin
              perform_extraction(source_path, target_path)
              progress_info[:status] = :completed
            rescue => e
              write_audit("ERROR: #{source_path} - #{e.message}", source_path)
              progress_info[:status] = :error
              progress_info[:message] = e.message
            end
            
            block.call(progress_info) if block_given?
          end
        end

        # Template method for subclasses
        def perform_extraction(source, target)
          raise NotImplementedError
        end

        def calculate_target_name(source_path)
          if config.preserve_structure
            begin
              Pathname.new(source_path).relative_path_from(Pathname.new(config.source_dir)).to_s
            rescue ArgumentError
              File.basename(source_path)
            end
          else
            ConflictResolver.resolve(source_path, config.destination_dir, config.source_dir, @processed_targets, !config.archive_mode)
          end
        end

        def duplicate_content?(source_path, target_path)
          return false unless File.exist?(target_path)
          return false if File.size(source_path) != File.size(target_path)
          return true if config.verify_hash && calculate_hash(source_path) == calculate_hash(target_path)
          false
        end

        def calculate_hash(path)
          Digest::MD5.file(path).hexdigest
        end

        def write_audit(message, source_path = nil)
          @logger&.write(message, source_path)
        end

        def check_cancellation(engine, files, index, &block)
          if engine.cancel_requested
            write_audit("CANCELLED BY USER")
            block.call(source: nil, target: nil, current_index: index, total: files.size, status: :cancelled) if block_given?
            true
          else
            false
          end
        end
      end
    end
  end
end
