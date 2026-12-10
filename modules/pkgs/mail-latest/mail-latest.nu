def main [] {
    let id = himalaya envelope list --page-size 1 --json | from json | get envelopes.0.id
    let message = himalaya message read --json $id | from json
    let body = $message.parts | get $message.html_body.0 | get body
    if 'Html' in $body {
        $body.Html | w3m -T text/html
    } else {
        $body.Text
    }
}
