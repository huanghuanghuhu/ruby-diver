require 'spec_helper'
require 'ruby_diver/util/conflict_resolver'

RSpec.describe RubyDiver::Util::ConflictResolver do
  describe '.resolve' do
    let(:destination_dir) { '/dest' }
    let(:source_root) { '/src' }
    let(:source_path) { '/src/folder1/folder2/file.txt' }
    let(:filename) { 'file.txt' }
    let(:target_context) { File.join(destination_dir, filename) }

    before do
      allow(File).to receive(:exist?).and_return(false)
    end

    context 'when there is no collision' do
      it 'returns the original filename' do
        result = described_class.resolve(source_path, destination_dir, source_root)
        expect(result).to eq(filename)
      end
    end

    context 'when there is a collision with the filename' do
      before do
        allow(File).to receive(:exist?).with(target_context).and_return(true)
        # allow first level parent prepend to not collide
        allow(File).to receive(:exist?).with(File.join(destination_dir, 'folder2_file.txt')).and_return(false)
      end

      it 'prepends the parent folder name' do
        result = described_class.resolve(source_path, destination_dir, source_root)
        expect(result).to eq('folder2_file.txt')
      end
    end

    context 'when there is a collision with the parent folder prepended' do
      before do
        allow(File).to receive(:exist?).with(target_context).and_return(true)
        allow(File).to receive(:exist?).with(File.join(destination_dir, 'folder2_file.txt')).and_return(true)
        allow(File).to receive(:exist?).with(File.join(destination_dir, 'folder1_folder2_file.txt')).and_return(false)
      end

      it 'prepends the next parent folder name' do
        result = described_class.resolve(source_path, destination_dir, source_root)
        expect(result).to eq('folder1_folder2_file.txt')
      end
    end

    context 'when all parent folders still cause collisions' do
      before do
        allow(File).to receive(:exist?).and_return(true)
      end

      it 'falls back to an MD5 hash' do
        short_hash = Digest::MD5.hexdigest(source_path)[0..7]
        expected_filename = "#{short_hash}_#{filename}"
        
        result = described_class.resolve(source_path, destination_dir, source_root)
        expect(result).to eq(expected_filename)
      end
    end

    context 'when checking against session_targets instead of disk' do
      let(:session_targets) { [target_context] }

      it 'resolves collision using session_targets array when check_disk is false' do
        # Do not stub File.exist? to true, it's false by default in the top before block
        result = described_class.resolve(source_path, destination_dir, source_root, session_targets, false)
        expect(result).to eq('folder2_file.txt')
      end

      it 'returns original filename when no session collision and check_disk is false' do
        result = described_class.resolve(source_path, destination_dir, source_root, [], false)
        expect(result).to eq(filename)
      end
    end

    context 'when source_path cannot be resolved relative to source_root' do
      let(:source_path) { '/outside/folder/file.txt' }
      let(:source_root) { '/src' }

      before do
        allow(File).to receive(:exist?).with(target_context).and_return(true)
        allow(File).to receive(:exist?).with(File.join(destination_dir, 'folder_file.txt')).and_return(false)
      end

      it 'falls back to splitting the absolute path and prepending its parts' do
        result = described_class.resolve(source_path, destination_dir, source_root)
        expect(result).to eq('folder_file.txt')
      end
    end
  end
end