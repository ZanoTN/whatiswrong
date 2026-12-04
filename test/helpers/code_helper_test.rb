require "test_helper"

class CodeHelperTest < ActionView::TestCase
  test "highlights a JSON array backtrace one frame per line, library frames muted" do
    html = highlight_backtrace(%q(["/app/models/user.rb:42:in 'User#save'", "/bundle/gems/x-1.0/lib/x.rb:10:in 'run'"]))
    frames = html.split("\n")

    assert_equal 2, frames.size
    assert_includes frames.first, %(<span class="bt-file">user.rb</span>)
    assert_includes frames.first, %(<span class="bt-lineno">42</span>)
    assert_includes frames.first, %(<span class="bt-method">User#save</span>)
    assert_includes frames.last, %(class="bt-frame bt-lib")
  end

  test "highlights JavaScript and Python frames and escapes other lines" do
    html = highlight_backtrace("Error: <b>\n    at Foo.bar (/srv/index.js:10:5)\n  File \"/app/main.py\", line 7, in handler")

    assert_includes html, "Error: &lt;b&gt;"
    assert_includes html, %(<span class="bt-method">Foo.bar</span>)
    assert_includes html, %(<span class="bt-file">main.py</span>)
    assert_includes html, %(<span class="bt-method">handler</span>)
  end

  test "highlights JSON and leaves other text unchanged" do
    assert_includes highlight_json(%q({"a":"<x>"})), %(<span class="s2">"&lt;x&gt;"</span>)
    assert_equal "not json", highlight_json("not json")
    assert_equal "", highlight_json(nil)
  end

  test "highlights code in a known language" do
    assert_includes highlight_code("def x; end", :ruby), %(<span class="k">def</span>)
  end
end
