require "spec"
require "../src/garnet-graphics-signals"

class CountingDrawingRenderer
  include Garnet::Graphics::DrawingRenderer

  getter submissions = 0

  def render(draws : Enumerable(Garnet::Graphics::Draw), target : Garnet::Graphics::RenderTarget)
    render_into(draws, target, nil)
  end

  private def render_into(draws : Enumerable(Garnet::Graphics::Draw), target : Garnet::Graphics::RenderTarget, destination : Garnet::Graphics::Texture?)
    @submissions += 1
    destination || Garnet::Graphics::Texture.new(Garnet::Graphics::Image.new(target.width, target.height, Bytes.new(target.width*target.height*4, 0_u8)))
  end

  private def destroy_transient(texture : Garnet::Graphics::Texture) : Nil
  end

  private def check
  end
end
