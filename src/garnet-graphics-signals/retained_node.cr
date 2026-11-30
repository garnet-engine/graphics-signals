module Garnet::Graphics
  # Exposes a signal-backed drawing to renderers loaded with `garnet-graphics-signals`.
  abstract class ReactiveNode
    abstract def drawing : Signals::Readable(Drawing)

    protected def readable(value : Signals::Readable(T)) : Signals::Readable(T) forall T
      value
    end

    protected def readable(value : T) : Signals::Readable(T) forall T
      Signals::Constant.new(value)
    end

    protected def layer(content : Drawing, opacity : Float32) : Drawing
      raise ArgumentError.new("Opacity must be finite and within 0..1") unless opacity.finite? && (0_f32..1_f32).includes?(opacity)
      return content if opacity == 1_f32
      Drawing.new([LayerOp.new(content, opacity).as(DrawingOp)])
    end
  end

  class ReactivePrimitive < ReactiveNode
    getter drawing : Signals::Readable(Drawing)

    def initialize(@primitive : Primitive,
                   transform : Garnet::Math::Mat4 | Signals::Readable(Garnet::Math::Mat4) = Garnet::Math::Mat4.identity,
                   opacity : Float32 | Signals::Readable(Float32) = 1_f32)
      transform_source = readable(transform)
      opacity_source = readable(opacity)
      @drawing = Signals::Computed.new do
        content = Drawing.new([PrimitiveOp.new(@primitive, transform_source.get).as(DrawingOp)])
        layer(content, opacity_source.get)
      end
    end
  end

  class ReactivePicture < ReactiveNode
    getter drawing : Signals::Readable(Drawing)

    def initialize(content : Drawing | Signals::Readable(Drawing),
                   transform : Garnet::Math::Mat4 | Signals::Readable(Garnet::Math::Mat4) = Garnet::Math::Mat4.identity,
                   opacity : Float32 | Signals::Readable(Float32) = 1_f32)
      content_source = readable(content)
      transform_source = readable(transform)
      opacity_source = readable(opacity)
      @drawing = Signals::Computed.new do
        picture = Drawing.new([PictureOp.new(content_source.get, transform_source.get).as(DrawingOp)])
        layer(picture, opacity_source.get)
      end
    end
  end

  class ReactiveGroup < ReactiveNode
    getter drawing : Signals::Readable(Drawing)

    def initialize(children : Enumerable(ReactiveNode),
                   transform : Garnet::Math::Mat4 | Signals::Readable(Garnet::Math::Mat4) = Garnet::Math::Mat4.identity,
                   opacity : Float32 | Signals::Readable(Float32) = 1_f32)
      retained_children = children.to_a.dup
      transform_source = readable(transform)
      opacity_source = readable(opacity)
      @drawing = Signals::Computed.new do
        operations = retained_children.map do |child|
          PictureOp.new(child.drawing.get).as(DrawingOp)
        end
        content = Drawing.new(operations)
        transformed = Drawing.new([PictureOp.new(content, transform_source.get).as(DrawingOp)])
        layer(transformed, opacity_source.get)
      end
    end
  end
end
