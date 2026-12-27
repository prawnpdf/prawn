# Prawn by Example

The Ruby files here are the source of the *Prawn by Example* PDF. Start with
[creating a document](basic_concepts/creation.rb), or use these examples to find
an API by the result you want:

| Task | Example |
| --- | --- |
| Track the cursor as you add content | [Cursor](basic_concepts/cursor.rb) |
| Continue text that did not fit in a box | [Text box excess](text/text_box_excess.rb) |
| Position content relative to its container | [Nested bounding boxes](bounding_box/nesting.rb) |
| Arrange content in a grid | [Grid content](layout/content.rb) |
| Fit an image within a width and height | [Image fit](images/fit.rb) |
| Number pages after adding content | [Page numbering](repeatable_content/page_numbering.rb) |

For the complete list in reading order, see [the manual manifest](manual.rb).
Its `chapter` entries point to example files relative to this directory, without
`.rb`. To see the output alongside the code, follow the [manual build
instructions](../README.md#manual) and open `manual.pdf` in the repository root.
