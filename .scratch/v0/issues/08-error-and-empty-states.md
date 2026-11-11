# Error and empty states

Type: grilling
Status: resolved
Blocked by:

## Question

What does v0 show the user when a feed address is invalid, there is no network, a feed has no episodes, or an episode's audio fails to play?

## Answer

Use the standard Flutter pattern for each case:

- Invalid feed address: red error text under the address field.
- No network, or audio fails to play: a brief message sliding up from the bottom (SnackBar).
- Feed with no episodes: "No episodes found" shown where the list would be.
