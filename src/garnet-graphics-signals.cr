require "garnet-graphics"
require "garnet-signals"
require "weak_ref"
require "./garnet-graphics-signals/retained_node"

module Garnet::Graphics
  private class ReactiveDrawingCacheEntry
    getter source : WeakRef(Signals::Readable(Drawing))
    getter revision : UInt64
    getter texture : Texture

    def initialize(source : Signals::Readable(Drawing), @revision, @texture)
      @source = WeakRef.new(source.as(Signals::Readable(Drawing)))
    end
  end

  module DrawingRenderer
    # Render a signal-backed drawing once per semantic revision and output
    # profile. The retained generic texture owns the backend result normally.
    def render(source : Signals::Readable(Drawing), target : RenderTarget, samples : Int32 = 2) : Texture
      snapshot = source.snapshot
      cache = @__garnet_reactive_drawing_cache ||= Hash(Tuple(UInt64, Int32, Int32, Int32), ReactiveDrawingCacheEntry).new
      cache.reject! { |_key, entry| entry.source.value.nil? }
      key = {snapshot.source_id, target.width, target.height, samples}

      if entry = cache[key]?
        if entry.source.value.try(&.same?(source)) && entry.revision == snapshot.revision
          return entry.texture
        end
      end

      texture = render(snapshot.value, target, samples)
      cache[key] = ReactiveDrawingCacheEntry.new(source, snapshot.revision, texture)
      texture
    end

    def render(node : ReactiveNode, target : RenderTarget, samples : Int32 = 2) : Texture
      render(node.drawing, target, samples)
    end
  end
end
