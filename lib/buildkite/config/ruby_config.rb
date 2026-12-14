# frozen_string_literal: true

module Buildkite::Config
  class RubyConfig
    MASTER_RUBY_IMAGE = "rubylang/ruby:master"
    MASTER_DEBUG_RUBY_IMAGE = "rubylang/ruby:master-debug"

    class << self
      def master_ruby
        new(version: MASTER_RUBY_IMAGE)
      end

      def master_debug_ruby
        new(version: MASTER_DEBUG_RUBY_IMAGE)
      end

      def yjit_ruby
        # Adds yjit: onto the master ruby image string so we
        # know when to turn on YJIT via the environment variable.
        new(version: "yjit:#{MASTER_RUBY_IMAGE}", yjit: true)
      end

      def zjit_ruby
        # Adds zjit: onto the master ruby image string so we
        # know when to turn on ZJIT via the environment variable.
        # ZJIT is experimental, so its failures do not fail the build.
        new(version: "zjit:#{MASTER_RUBY_IMAGE}", zjit: true, soft_fail: true)
      end
    end

    attr_accessor :soft_fail
    attr_reader :version, :yjit, :zjit, :prefix

    def initialize(version:, soft_fail: nil, prefix: nil, yjit: false, zjit: false)
      @prefix = prefix
      @version = version
      @yjit = yjit
      @zjit = zjit
      @build = !yjit && !zjit

      if soft_fail
        @soft_fail = soft_fail
      end
    end

    def image_key
      ruby_image.gsub(/\W/, "-")
    end

    def image_name_for(suffix = "build_id", short: false)
      "#{mangle_name(ruby_image)}-#{mangle_tag_suffix(suffix)}"
    end

    def ruby_image
      if yjit_enabled?
        @version.sub("yjit:", "")
      elsif zjit_enabled?
        @version.sub("zjit:", "")
      else
        "#{@prefix}#{@version}"
      end
    end

    # A shortened version of the name for the Buildkite label.
    def short_ruby
      if @version == RubyConfig::MASTER_RUBY_IMAGE
        "master"
      elsif @version == RubyConfig::MASTER_DEBUG_RUBY_IMAGE
        "master-debug"
      elsif yjit_enabled?
        "yjit"
      elsif zjit_enabled?
        "zjit"
      else
        @version.to_s.sub(/^ruby:|:latest$/, "")
      end
    end

    def build?
      @build
    end

    def soft_fail?
      @soft_fail
    end

    def yjit_enabled?
      @yjit
    end

    def zjit_enabled?
      @zjit
    end

    def ==(other)
      other.is_a?(RubyConfig) &&
        other.prefix == prefix &&
        other.version == version &&
        other.yjit_enabled? == yjit_enabled? &&
        other.zjit_enabled? == zjit_enabled? &&
        other.build? == build? &&
        other.soft_fail? == soft_fail?
    end

    def eql?(other)
      self == other
    end

    def hash
      [self.class.name, prefix, version, yjit_enabled?, zjit_enabled?, build?, soft_fail?].hash
    end

    private
      def mangle_name(name)
        name.to_s.tr("^A-Za-z0-9", "-")
      end

      def mangle_tag_suffix(name)
        name.to_s.gsub(/[^A-Za-z0-9_.-]/, "-")
      end
  end
end
