require "./spec_helper"

alias ReactiveGraphics = Garnet::Graphics

private class TestPrimitive < ReactiveGraphics::Primitive
  def each_draw(&block : ReactiveGraphics::Draw ->)
  end
end

describe Garnet::Graphics::ReactiveNode do
  it "retains node identity while publishing changed transform revisions" do
    transform = Garnet::Signals::State.new(Garnet::Math::Mat4.identity)
    primitive = TestPrimitive.new
    node = Garnet::Graphics::ReactivePrimitive.new(primitive, transform: transform)

    first = node.drawing.snapshot
    first_op = first.value[0].as(Garnet::Graphics::PrimitiveOp)
    first_op.primitive.same?(primitive).should be_true

    transform.set(Garnet::Math::Mat4.identity.translate(12_f32, 4_f32))
    second = node.drawing.snapshot
    second.source_id.should eq(first.source_id)
    second.revision.should be > first.revision
    second.value[0].as(Garnet::Graphics::PrimitiveOp).transform.transform(0_f32, 0_f32).should eq({12_f32, 4_f32})
  end

  it "composes child revisions without rebuilding unaffected siblings" do
    left_transform = Garnet::Signals::State.new(Garnet::Math::Mat4.identity)
    left = Garnet::Graphics::ReactivePrimitive.new(TestPrimitive.new, transform: left_transform)
    right = Garnet::Graphics::ReactivePrimitive.new(TestPrimitive.new)
    group = Garnet::Graphics::ReactiveGroup.new([left.as(Garnet::Graphics::ReactiveNode), right.as(Garnet::Graphics::ReactiveNode)])
    group.drawing.get
    right_revision = right.drawing.revision
    group_revision = group.drawing.revision

    left_transform.set(Garnet::Math::Mat4.identity.translate(3_f32, 0_f32))
    group.drawing.get

    group.drawing.revision.should be > group_revision
    right.drawing.revision.should eq(right_revision)
  end

  it "applies group transform and opacity as ordinary drawing operations" do
    opacity = Garnet::Signals::State.new(0.5_f32)
    child = Garnet::Graphics::ReactivePrimitive.new(TestPrimitive.new)
    group = Garnet::Graphics::ReactiveGroup.new(
      [child.as(Garnet::Graphics::ReactiveNode)],
      transform: Garnet::Math::Mat4.identity.translate(5_f32, 6_f32),
      opacity: opacity
    )

    layer = group.drawing.get[0].as(Garnet::Graphics::LayerOp)
    layer.opacity.should eq(0.5_f32)
    picture = layer.content[0].as(Garnet::Graphics::PictureOp)
    picture.transform.transform(0_f32, 0_f32).should eq({5_f32, 6_f32})
  end

  it "renders a retained node through the revision cache" do
    renderer = CountingDrawingRenderer.new
    node = Garnet::Graphics::ReactivePrimitive.new(TestPrimitive.new)
    target = Garnet::Graphics::RenderTarget.new(8, 8)

    renderer.render(node, target, samples: 1)
    renderer.render(node, target, samples: 1)

    renderer.submissions.should eq(1)
  end
end
