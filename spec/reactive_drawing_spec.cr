require "./spec_helper"

describe Garnet::Graphics::DrawingRenderer do
  it "reuses a rendered output until its drawing signal changes" do
    first = Garnet::Graphics::Drawing.new([] of Garnet::Graphics::DrawingOp)
    second = Garnet::Graphics::Drawing.record { |recorder| recorder.draw_image(Garnet::Graphics::TextureRegion.new(Garnet::Graphics::Drawing.white), 1_f32, 1_f32) }
    source = Garnet::Signals::State.new(first)
    renderer = CountingDrawingRenderer.new
    target = Garnet::Graphics::RenderTarget.new(8, 8)

    initial = renderer.render(source, target, samples: 1)
    renderer.render(source, target, samples: 1).resource.same?(initial.resource).should be_true
    renderer.submissions.should eq(1)

    source.set(second)
    changed = renderer.render(source, target, samples: 1)
    changed.resource.same?(initial.resource).should be_false
    renderer.submissions.should eq(2)
  end

  it "keeps target extent and sampling profile in the cache key" do
    source = Garnet::Signals::State.new(Garnet::Graphics::Drawing.new([] of Garnet::Graphics::DrawingOp))
    renderer = CountingDrawingRenderer.new

    renderer.render(source, Garnet::Graphics::RenderTarget.new(8, 8), samples: 1)
    renderer.render(source, Garnet::Graphics::RenderTarget.new(16, 8), samples: 1)
    renderer.submissions.should eq(2)
  end
end
