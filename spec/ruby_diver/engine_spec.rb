require 'spec_helper'
require 'ruby_diver/engine'
require 'fileutils'
require 'tmpdir'
require 'time'

RSpec.describe RubyDiver::Engine do
  let(:tmp_dir) { Dir.mktmpdir('ruby_diver_test') }
  let(:source_dir) { File.join(tmp_dir, 'source') }
  let(:dest_dir) { File.join(tmp_dir, 'dest') }
  let(:extensions) { 'txt,jpg' }
  let(:options) { { dry_run: false } }
  
  before do
    FileUtils.mkdir_p(source_dir)
    FileUtils.mkdir_p(dest_dir)
    
    # Prevent actual log files from being written during tests
    allow(RubyDiver::Util::AuditLogger).to receive(:new).and_return(instance_double(RubyDiver::Util::AuditLogger, write: nil, close: nil))
    
    # 1. Standard files
    File.write(File.join(source_dir, 'file1.txt'), 'content1')
    
    # 2. Nested files
    FileUtils.mkdir_p(File.join(source_dir, 'a', 'b', 'c'))
    File.write(File.join(source_dir, 'a', 'b', 'c', 'nested.txt'), 'nested content')
    
    # 3. Uppercase extensions (test case insensitivity)
    File.write(File.join(source_dir, 'upper.JPG'), 'image content')
    
    # 4. Special characters
    File.write(File.join(source_dir, 'special !@#$%^&().txt'), 'special chars')
    
    # 5. Hidden files
    File.write(File.join(source_dir, '.hidden.txt'), 'hidden content')
    
    # 6. Ignored extension
    File.write(File.join(source_dir, 'ignored.png'), 'png content')
  end

  after do
    FileUtils.remove_entry(tmp_dir)
  end

  subject { described_class.new(source_dir, dest_dir, extensions, options) }

  describe '#initialize' do
    it 'normalizes extensions' do
      engine = described_class.new(source_dir, dest_dir, '.TXT, JPG , ')
      expect(engine.extensions).to eq(['.txt', '.jpg'])
    end

    it 'expands paths' do
      expect(subject.source_dir).to eq(File.expand_path(source_dir))
      expect(subject.destination_dir).to eq(File.expand_path(dest_dir))
    end
  end

  describe '#pre_scan' do
    it 'finds all matching files including nested and case-insensitive ones' do
      files = subject.pre_scan
      basenames = files.map { |f| File.basename(f) }
      
      expect(basenames).to include('file1.txt', 'nested.txt', 'upper.JPG', 'special !@#$%^&().txt', '.hidden.txt')
      expect(basenames).not_to include('ignored.png')
      expect(files.size).to eq(5)
    end

    it 'filters by filename pattern (regex)' do
      engine = described_class.new(source_dir, dest_dir, 'txt', filename_pattern: '^file\d')
      files = engine.pre_scan
      expect(files.map { |f| File.basename(f) }).to contain_exactly('file1.txt')
    end

    it 'filters by minimum size' do
      File.write(File.join(source_dir, 'large.txt'), 'a' * 100)
      
      # file1.txt is ~8 bytes, large.txt is 100
      engine = described_class.new(source_dir, dest_dir, 'txt', min_size: 50)
      basenames = engine.pre_scan.map { |f| File.basename(f) }
      expect(basenames).to include('large.txt')
      expect(basenames).not_to include('file1.txt')
    end

    it 'filters by maximum size' do
      File.write(File.join(source_dir, 'massive.txt'), 'a' * 1000)
      
      engine = described_class.new(source_dir, dest_dir, 'txt', max_size: 500)
      basenames = engine.pre_scan.map { |f| File.basename(f) }
      expect(basenames).to include('file1.txt')
      expect(basenames).not_to include('massive.txt')
    end

    it 'filters by date (after_date)' do
      old_file = File.join(source_dir, 'old.txt')
      File.write(old_file, 'old')
      # Set mtime to 1 year ago
      FileUtils.touch(old_file, mtime: Time.now - (3600 * 24 * 365))
      
      engine = described_class.new(source_dir, dest_dir, 'txt', verify_date: true, after_date: Time.now - 3600)
      basenames = engine.pre_scan.map { |f| File.basename(f) }
      expect(basenames).not_to include('old.txt')
      expect(basenames).to include('file1.txt')
    end

    it 'ignores files inside the destination directory if it is a subdirectory of the source' do
      sub_dest = File.join(source_dir, 'output_folder')
      FileUtils.mkdir_p(sub_dest)
      File.write(File.join(sub_dest, 'captured.txt'), 'already here')
      
      engine = described_class.new(source_dir, sub_dest, 'txt')
      basenames = engine.pre_scan.map { |f| File.basename(f) }
      expect(basenames).not_to include('captured.txt')
      expect(basenames).to include('file1.txt')
    end
  end

  describe '#run' do
    context 'standard extraction' do
      it 'copies files and maintains flattening by default' do
        subject.run
        expect(File.exist?(File.join(dest_dir, 'file1.txt'))).to be true
        expect(File.exist?(File.join(dest_dir, 'nested.txt'))).to be true
      end

      it 'moves files when move_mode is true' do
        engine = described_class.new(source_dir, dest_dir, 'txt', move_mode: true)
        src_file = File.join(source_dir, 'file1.txt')
        engine.run
        expect(File.exist?(File.join(dest_dir, 'file1.txt'))).to be true
        expect(File.exist?(src_file)).to be false
      end

      it 'respects dry_run' do
        engine = described_class.new(source_dir, dest_dir, 'txt', dry_run: true)
        engine.run
        # Check that dest_dir doesn't contain any txt files
        expect(Dir.glob(File.join(dest_dir, "*.txt"))).to be_empty
      end
    end

    context 'conflict resolution' do
      before do
        # Create a collision: same filename in different folders
        FileUtils.mkdir_p(File.join(source_dir, 'other'))
        File.write(File.join(source_dir, 'other', 'file1.txt'), 'different content')
      end

      it 'resolves name collisions by prepending folder names' do
        subject.run
        expect(File.exist?(File.join(dest_dir, 'file1.txt'))).to be true
        expect(File.exist?(File.join(dest_dir, 'other_file1.txt'))).to be true
      end

      it 'preserves structure when option is set' do
        engine = described_class.new(source_dir, dest_dir, 'txt', preserve_structure: true)
        engine.run
        expect(File.exist?(File.join(dest_dir, 'a', 'b', 'c', 'nested.txt'))).to be true
      end
    end

    context 'archive mode' do
      let(:zip_dest) { File.join(tmp_dir, 'output.zip') }
      let(:options) { { archive_mode: true } }
      
      it 'creates a zip archive containing matching files' do
        subject = described_class.new(source_dir, zip_dest, 'txt', options)
        subject.run
        expect(File.exist?(zip_dest)).to be true
        
        Zip::File.open(zip_dest) do |zip|
          expect(zip.entries.any? { |e| e.name.include?('file1.txt') }).to be true
          expect(zip.entries.any? { |e| e.name.include?('nested.txt') }).to be true
        end
      end
    end

    context 'deduplication' do
      it 'skips duplicates by hash when verify_hash is true' do
        # Create a file in destination that is identical to source/file1.txt
        File.write(File.join(dest_dir, 'file1.txt'), 'content1')
        
        engine = described_class.new(source_dir, dest_dir, 'txt', verify_hash: true)
        
        results = []
        engine.run { |info| results << info[:status] }
        
        expect(results).to include(:skipped)
      end
    end

    context 'cancellation' do
      it 'stops processing when cancel_requested is set' do
        engine = described_class.new(source_dir, dest_dir, 'txt')
        
        processed_count = 0
        engine.run do |info|
          # The block is called multiple times per file (pending, completed/error)
          # We only count when it enters the 'pending' state
          if info[:status] == :pending
            processed_count += 1
            engine.cancel_requested = true
          end
        end
        
        # We expect it to stop after the first file is processed and the flag is checked at the start of the next iteration
        expect(processed_count).to eq(1)
      end
    end

    context 'error handling' do
      it 'continues processing other files when a single copy fails' do
        # Mock FileUtils.cp to fail only for file1.txt
        allow(FileUtils).to receive(:cp).and_call_original
        allow(FileUtils).to receive(:cp).with(File.join(source_dir, 'file1.txt'), any_args).and_raise("Permission Denied")

        engine = described_class.new(source_dir, dest_dir, 'txt', options)
        
        results = []
        engine.run { |info| results << info[:status] }

        expect(results).to include(:error)
        expect(results).to include(:completed)
        expect(File.exist?(File.join(dest_dir, 'nested.txt'))).to be true
      end
    end
  end
end
