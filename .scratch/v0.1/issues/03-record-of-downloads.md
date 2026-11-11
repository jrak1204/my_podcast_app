## Question

How does the app record what is downloaded?

## Resolution

A small SQLite database (not a JSON file): it handles updates from the downloader, the UI and delete safely, and can list downloads by show.
