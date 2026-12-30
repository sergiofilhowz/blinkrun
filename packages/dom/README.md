# dom

The node tree, names as atoms, the HTML parser and serialiser. See `src/dom.kova` for the types.

```kova
var d: dom::Dom = dom::Dom.new()
let document: dom::NodeId = d->create_document(true)          // true: an HTML document
html::parse(mut d, document, text, scripting)                 // `dom::html`; a whole document
d.node(id)  d->edit(id)                                       // a view of the node, a writable one
d->append(parent, node)  d->insert(parent, node, before)  d->remove(node)
d->set_attribute(node, names::CLASS, "a b")  d->remove_attribute(node, name)  d.attribute(node, name) ?String
d->set_data(text, "…")  d->replace_data(text, offset16, count16, "…")
d.atoms->intern("x")  d.atoms.find("x")  d.atoms.text(atom)   // `dom::names` has the fixed ones
```

- **A document in pieces.** `html::Parser.new(document, scripting)`, `->write(text)`, `->run(mut d) Step`: `NeedInput`,
  `Script { node }` (run it, then `->run` again), `Done` after `->finish()`. For `document.write` from the running
  script: `let rest = p->take_rest()` at the first one, `->write(text)` and `->run` for each, and `->give_rest(rest)`
  after the script. A tag that isn't complete waits for the next piece.
- **Custom elements.** `parser.customs` holds the names that are defined, each with the local name it is for (its own, or `p` for
  one that extends `p`). `run` stops three times at the start tag of such an element, `Step.Custom{ node, stage }`: `Made`, when it
  has no attributes and no parent (`parser.coming_is(d)` is what its `is` will say; run the constructor; `parser->give(mut d, node)` takes another element for it), `Filled` with its
  attributes, `Inserted` before anything in it is read. Not in templates and not in fragments.
- **After the end.** `html::Parser.resume(document, html, head, body)` goes on where the parser of `createHTMLDocument` stands,
  for `document.write` without `open()`: give it the elements the document was made with, `write` and `run`.
- **Fragments.** `html::parse_fragment(mut d, context, text, scripting, declarative_shadow) NodeId` returns a fragment;
  `d->append(parent, fragment)` moves its children.
- **Attributes with a namespace.** `d.attribute(node, name)`, `set_attribute` and `remove_attribute` are for what the browser
  reads itself: an attribute without a namespace, or `xlink:href` and its kind in theirs. For what scripts mean by a name there
  are `d.node(n).named_attribute(name) ?Attribute`, `set_named_attribute` and `remove_named_attribute` (the first of that name),
  and `attribute_in`, `set_attribute_in` and `remove_attribute_in` with the namespace. `Mutation.Attribute` tells it, too.
  `d.is_attribute(one, names::XLINK_HREF)` says whether an attribute is that one, whatever its prefix.
- **Templates.** `d.is_in_template(node)`: no script runs there, so `noscript` is read and written as elements and escaped text,
  whatever `scripting` says.
- **Records.** Every change adds to `d.mutations` and to `d.version`. A reader keeps a place counted from the start of
  time: record `n` is `d.mutations[n - d.drained]`. `d->take_mutations()` drains them. `d.reslotted` tells which hosts
  had their slots assigned again, and in which `version`: no record does.
- **Shadow trees.** `d->attach_shadow(host, info)`; slots are assigned at every change.
  `d->assign_manually(slot, nodes)` is `slot.assign()`: `d.given` and `d.given_to` keep what it was given, wherever the slot and
  the nodes are, and `d.assigned` has those of it that show now. `flat_parent`, `flat_first_child`
  and `flat_next` walk the flat tree. `Inserted { parent: host, node: root }` tells of a new root.
- **`use` elements.** `d.use_target(user) NodeId` is the element that the address leads to: the one with the id in the same tree, or,
  for `<use href="icons.svg#a">`, what `d->set_far_use(user, target)` was told by who loads that file. The file is a document of
  this `Dom` that isn't shown itself; 0 says that nothing came of it. `d->unset_far_use(user)` when the address is another one.
- **`match` on names.** `match` takes constants of its own module only: a module that needs it copies the ones it uses.
- Not freed by itself: `d->release(node)` when no script holds a node that is out of the tree. Its id names another node later, with
  another `generation`; `d.released_at` tells which records may name nodes that are gone.

## Tests against public suites

`kova run --release cmd/html5lib -- <html5lib-tests>/tokenizer <wpt>/html/syntax/parsing/resources`, each test with its
text whole and a byte at a time:

| | Passed | Not |
|---|---|---|
| Tokenizer | 14,038 of 14,092 | 54: `<?x>` as a processing instruction |
| Tree construction | 7,446 of 7,808 | 350: `<?x>` as a processing instruction; 12: tests that run scripts |

The standard makes processing instructions of `<?x>` since 2025; Chromium 145 still reads a comment, and so does this.
