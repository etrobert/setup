def db [] {
    let path = "~/.local/share/capture.db" | path expand

    # `open` cannot create a database, so build it in memory and save it.
    if not ($path | path exists) {
        stor open | query db "create table captures (
      id integer primary key,
      created_at text not null default current_timestamp,
      text text not null,
      processed_at text
    )"
        stor export --file-name $path
    }

    open $path
}

# Append an item to the capture log.
def "main add" [...words: string] {
    if ($words | is-empty) { error make {msg: "add takes the item text"} }
    db | query db "insert into captures (text) values (?)" --params [
        ($words | str join " ")
    ]
    null
}

# List unprocessed items.
def "main list" [] {
    db | query db "select id as \"index\", created_at, text from captures
      where processed_at is null
      order by created_at desc, id desc"
}

# Mark an item processed.
def "main done" [id: int] {
    let marked = db | query db "update captures set processed_at = current_timestamp
    where id = ? and processed_at is null returning id" --params [$id]
    if ($marked | is-empty) { error make {msg: $"no unprocessed item ($id)"} }
}

def main [] { help main }
