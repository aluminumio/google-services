require 'spec_helper'
require 'open3'
require 'tmpdir'
require 'google_services/cli'

RSpec.describe GoogleServices::CLI do
  describe "loading the library" do
    it "does not load the CLI, dotenv or other CLI gems" do
      script = 'require "google_services"; print [defined?(GoogleServices::CLI), defined?(Dotenv), defined?(Thor), defined?(WEBrick)].compact.inspect'
      out, err, status = Open3.capture3(RbConfig.ruby, '-Ilib', '-rbundler/setup', '-e', script, chdir: File.expand_path('..', __dir__))
      expect(status).to be_success, err
      expect(out).to eq('[]')
    end

    it "has no CLI gem among its runtime dependencies" do
      spec = Gem::Specification.load(File.expand_path('../google-services.gemspec', __dir__))
      expect(spec.runtime_dependencies.map(&:name)).not_to include('dotenv', 'thor', 'tty-prompt', 'tty-table', 'launchy', 'webrick')
    end
  end

  describe "#save_config" do
    around { |example| Dir.mktmpdir { |dir| @dir = dir; example.run } }

    let(:path) { File.join(@dir, 'google-services.yml') }
    let(:cli) { described_class.new([], config: path) }

    it "writes the file readable by its owner only" do
      cli.send(:save_config, 'google_refresh_token' => 'secret')
      expect(File.stat(path).mode & 0o777).to eq(0o600)
      expect(YAML.load_file(path)).to eq('google_refresh_token' => 'secret')
    end

    it "makes an existing file readable by its owner only" do
      File.write(path, "{}\n")
      File.chmod(0o644, path)
      cli.send(:save_config, 'google_refresh_token' => 'secret')
      expect(File.stat(path).mode & 0o777).to eq(0o600)
    end
  end

  describe "#oauth_callback" do
    let(:cli) { described_class.new }

    it "takes the code when the state matches" do
      expect(cli.send(:oauth_callback, { 'code' => 'abc', 'state' => 'expected' }, 'expected')).to eq(['abc', nil])
    end

    it "refuses a code with another state" do
      expect(cli.send(:oauth_callback, { 'code' => 'abc', 'state' => 'other' }, 'expected')).to eq([nil, 'Invalid state'])
    end

    it "refuses a code with no state" do
      expect(cli.send(:oauth_callback, { 'code' => 'abc' }, 'expected')).to eq([nil, 'Invalid state'])
    end

    it "gives Google's error when the state matches" do
      expect(cli.send(:oauth_callback, { 'error' => 'access_denied', 'state' => 'expected' }, 'expected')).to eq([nil, 'access_denied'])
    end
  end
end
