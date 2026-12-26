# ForeverBankTracker (v2.7.0)
**Author:** EuleZockt

## Mail routing
- Right-click an item in the Organizer or another item view and choose a saved character to create an account-wide routing rule for that item ID.
- When the mailbox is open, a themed routing panel appears beside it. **Prepare rule mail** attaches matching items from your current character's bags for the first recipient with available items.
- The addon prepares at most 12 stacks per message. Review the recipient and attachments, then use the game's Send button. Click Prepare again after sending to prepare remaining items or the next recipient.
- **Add class/profession roleplay text** is enabled by default. It adds a localized subject and a message flavored by the sender's and recipient's classes, with references to their highest-priority learned professions when available; uncheck it for neutral mail. The draft remains editable, and the game's Send button is still required.
- Bank/equipped items are not mailed. Items that the game refuses to attach are reported; the addon never sends a message automatically.
- Existing realm-qualified character records and routing targets are upgraded when that character next logs in.

## New in v2.6.0
- **Account-wide mail rules:** Assign a recipient to items from the Organizer with a right-click.
- **Mailbox preparation:** Prepare up to 12 matching bag stacks for one recipient at a time; the game's Send button remains the final confirmation.

## New in v2.4.0
- **UI Header Metadata:** Displays the addon version (`v2.4.0`) and creator (`by EuleZockt` / `von EuleZockt`) directly in the main window title bar and minimap tooltip.
- **Custom Minimap & Title Icon:** Added `Textures\MinimapIcon.tga` derived from the addon logo for the minimap button and title bar, with automatic fallback to a standard WoW icon if custom textures fail to load.

## Organizer
- The Organizer tab groups matching items account-wide and shows where they are stored across character bags and banks.
- Filter to items present in multiple inventories, then narrow the results to materials, consumables, or other item categories.

## Professions
- The Professions tab shows saved characters as collapsed roots, with learned professions, skill levels, expandable known-recipe lists, and required ingredient stock nested beneath them. Expand a character to view its professions. Expand a recipe to compare required ingredients with saved bag and bank scans from all characters and see the estimated crafts supported by that stock. Expand an ingredient to see its quantities in each character's bags and bank. Open each learned profession after installing an update to capture its recipes and ingredients. Counts reflect the last scan for each character; currency and other non-item costs are excluded.
