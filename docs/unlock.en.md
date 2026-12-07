# Unlocking the OnePlus 16 (PYB110) bootloader

Accurate as of November 2026. The rules change — check the official site before
you start: the waiting time you spend cannot be recovered.

## What you need

* The phone must be a **Chinese model** (CN). Global and Indian versions follow
  different rules and are not covered here.
* A OnePlus account **older than 60 days** at the time of the application.
* **Real identity verification**: passport data and a face check. The Chinese
  version requires a Chinese ID document.
* The phone must be **bound to that account and signed in for at least 7 days**.
* No more than **4 devices per year** per account.
* **30 days** between applications.

## Steps

1. Sign in to your OnePlus account on the phone and use it for at least 7 days.
2. Make sure the account is older than 60 days. A new account will not work.
3. Apply through Deep Testing (the app or the section on the manufacturer's
   site). You will need document details and a photo of your face.
4. Wait for approval. Usually **1–2 business days**, sometimes longer.
5. After approval the procedure is standard: `adb reboot bootloader`,
   `fastboot flashing unlock`. **Unlocking wipes all data.**

## What to expect afterwards

* **Play Integrity** will no longer pass in strict mode. Banking apps, Google
  Wallet and some games will refuse to work.
* **Loss of warranty** under the manufacturer's policy.
* The **widevine DRM level** may drop from L1 to L3 — HD streaming becomes
  unavailable.
* You can lock it again with `fastboot flashing lock`, but that wipes data again.

## What not to do

* Do not buy "unlocking services" from intermediaries. It breaks the terms and
  risks losing your account.
* Do not use unofficial tools that promise to bypass verification. Best case
  they do not work; worst case you get a brick.

## Warning: third-party EDL unlock (`ocdt` + engineering `abl`) & the "EDL downgrade" myth

You may see paid "remote EDL 9008 unlock" offers (temporarily flashing a donor
`ocdt` / engineering `abl`, unlocking, and flashing stock images back):

* **Classic `fastboot` is often lost:** without an official Deep Testing token
  in `oplusreserve1`, the stock CN `abl` often blocks bootloader `fastboot`,
  leaving only userspace `fastbootD`. If a bad `init_boot` or module causes an
  early bootloop before `fastbootD` loads, you have no `fastboot` rescue and
  need EDL 9008 again.
* **Why remote unlock exists while unbricking often requires mail-in:** both use
  the same Qualcomm EDL 9008 interface and paid server Auth, but a booting phone
  can enter EDL over software/USB without opening the chassis, whereas a hard
  brick often requires **removing the back glass and shorting motherboard Test
  Points**, stable direct USB handling, and protecting paid Auth credits.
* **The "EDL can always downgrade firmware" myth is dangerous:** modern
  OnePlus/OPPO/realme builds burn an **ARB (`qfuse`)** anti-rollback counter.
  Once `ARB > 0`, **even EDL 9008 cannot downgrade to an older build** — the
  SoC rejects older signed loaders at hardware level (permanent hard brick).
  Always check `ARB` before flashing!

## If you do not need unlocking

Unlocking is **not required** for installing Google, removing Chinese apps,
fixing notifications or battery behaviour. Android CN-to-Global Toolkit does all of that
over ADB. Root is not needed either.

## Links

* Deep Testing and the rules — the official OnePlus site, Bootloader section.
* Discussion on 4PDA — the OnePlus 16 thread.
