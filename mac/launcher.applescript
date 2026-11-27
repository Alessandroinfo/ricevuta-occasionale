-- Apre la Ricevuta Occasionale in una finestra di Chrome dedicata, dal file incluso nell'app.
-- Profilo separato: i dati salvati dall'app restano su questo Mac, in
-- ~/Library/Application Support/Ricevuta Occasionale.
set appFile to POSIX path of (path to me) & "Contents/Resources/app/index.html"
set profileDir to POSIX path of (path to application support folder from user domain) & "Ricevuta Occasionale/chrome"
do shell script "mkdir -p " & quoted form of profileDir
do shell script "open -na 'Google Chrome' --args --user-data-dir=" & quoted form of profileDir & " --no-first-run --no-default-browser-check --window-size=1400,950 --app=" & quoted form of ("file://" & appFile)
