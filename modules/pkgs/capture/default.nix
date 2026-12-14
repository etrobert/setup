_: {
  perSystem =
    { pkgs, ... }:
    {
      packages.capture = pkgs.writeShellApplication {
        name = "capture";

        runtimeInputs = [ pkgs.sqlite ];

        inheritPath = false;

        text = /* bash */ ''
          sql() {
            sqlite3 "$HOME/.local/share/capture.db" \
              ".timeout 5000" \
              "create table if not exists captures (
                id integer primary key,
                created_at text not null default current_timestamp,
                text text not null,
                processed_at text
              )" \
              "$@"
          }

          case "''${1-}" in
            add)
              # Reads stdin rather than arguments: `ssh tower capture` would re-split and unquote them.
              text=$(</dev/stdin)

              if [[ -z $text ]]; then
                echo "capture: nothing on stdin" >&2
                exit 1
              fi

              escaped=''${text//\'/\'\'}
              sql "insert into captures (text) values ('$escaped')"
              ;;

            list)
              sql ".mode box --wrap 60 --ww" \
                "select id, created_at, text from captures where processed_at is null order by id"
              ;;

            done)
              if [[ ! ''${2-} =~ ^[0-9]+$ ]]; then
                echo "capture: done takes an item id" >&2
                exit 1
              fi

              marked=$(sql "update captures set processed_at = current_timestamp
                where id = $2 and processed_at is null returning id")

              if [[ -z $marked ]]; then
                echo "capture: no unprocessed item $2" >&2
                exit 1
              fi
              ;;

            *)
              echo "usage: capture add <<< 'text' | capture list | capture done <id>" >&2
              exit 1
              ;;
          esac
        '';
      };
    };
}
