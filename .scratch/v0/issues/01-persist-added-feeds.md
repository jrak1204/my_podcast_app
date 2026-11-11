# Persist added feeds

Type: grilling
Status: resolved

## Question

When the app is closed and reopened, should a podcast the user added still be there?

## Answer

Yes. Saved feed addresses go in a JSON file that is read when the feed address input is used. Up to 10 addresses for now. The file lives in temporary (cache) storage, so it is deleted whenever temporary data is cleared; a missing file is a normal state, not an error.
