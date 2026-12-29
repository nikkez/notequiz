# Nuottivisa

Interaktiivinen G-avaimen nuotinlukuharjoittelija [Blood](https://github.com/anomalyco/blood)-kielellä.

## Käynnistys, käännös ja testit

Linuxilla asenna ensin `wgpu-native` (`v29.0.1.1`) kertaluontoisesti `/usr/local`-hakemistoon:

```sh
./scripts/install-wgpu-native.sh
```

Sen jälkeen komennot toimivat suoraan:

```sh
blood run
blood build -o ./note_quiz
blood check
blood lint
blood test
```

## Näppäimet ja ohjaimet

- **`C`–`H` / `B`** — vastaa suoraan sävelen kirjaimella (tai klikkaa painikkeita)
- **`P`** — pianonäppäimistötila (`A S D F G H J` = valkoiset, `W E T Y U` = mustat)
- **`I`** — mikrofonitila / kitaran sävelentunnistus (`pw-record` / `parec` / `arecord` / `ffmpeg`, mikä tahansa oktaavi)
- **`L`** — fraasitila päälle / pois (pelkkiä melodisia 4 nuotin fraaseja)
- **`V`** — sujuva läpisoitto päälle / pois (tunnistaa sujuvan läpisoiton takkuilevan ensisoiton jälkeen)
- **`R`** — aloita nouseva tai laskeva nuottirypäs vaikeimmasta nuotista
- **`K`** — näytä / piilota kiintopisteet
- **`M`** — äänet päälle / pois
- **`1`–`5`, `0`** — vaihda taitotasoa (`0` = vapaa harjoitus)
- **`Space`** — ohita nykyinen nuotti

## Ominaisuudet

- G-avaimen nuottiviivasto (`C4`–`A5`) vektoripiirroksena, apuviivat, kiintopisteoppaat ja animoitu visuaalinen palaute. Väärin soitettu nuotti näkyy harmaana katkoviivaisena haamunuottina (tarvittaessa `#`-merkillä) soitettavan nuotin kohdalla.
- 5 peräkkäin avautuvaa taitotasoa (`Kiintopisteet` → `Sujuvuus`) + vapaa harjoitus, reaktionopeusseuranta ja adaptiivinen harjoittelu ryppäineen.
- Melodiset 4 nuotin fraasit (C-duuri / a-molli): tulevat sekä adaptiivisesti harjoittelun seassa että omana `Fraasit (L)` -tilana; valmis fraasi piirretään kaarella ja soitetaan lopuksi yhtenä melodiapätkänä.
- Älykäs sujuva läpisoitto (`Sujuva (V)`): jos fraasin ensisoitossa tuli virheitä tai epäröintiä, sovellus soittaa mallin ja jää odottamaan sujuvaa läpisoittoa (≤ 1,5 s / nuotti, ≤ 4,5 s yhteensä). Vapaat tapailut ja uudelleenaloitukset sallitaan ilman tilastorangaistusta; jo ensisoitolla sujuvasti soitettu fraasi hyväksytään heti.
- Näytön hereilläpito ja automaattinen tauko: sovellus estää näytönsäästäjän/lepotilan harjoittelun aikana (`systemd-inhibit` + `xset s reset` / `xdg-screensaver` Linuxissa). Kahden minuutin hiljaisuuden jälkeen harjoitus menee tauolle (`Tauolla`) ja näyttö saa sammua; soitettu nuotti tai näppäimen painallus jatkaa automaattisesti.
- Valinnainen pianonäppäimistötila (`P`), syntetisoidut WAV-palauteäänet (`M`) ja kitaralle sopiva mikrofonitunnistus (`I`) 240 ms lukitusajalla.

## Tallennus ja välimuisti

- Edistyminen ja asetukset: `$XDG_DATA_HOME/note_quiz/stats.json` (oletus `~/.local/share/note_quiz/stats.json`)
- Syntetisoidut WAV-palauteäänet: `$XDG_CACHE_HOME/note_quiz/tones_v1/` (oletus `~/.cache/note_quiz/tones_v1/`)

## Dokumentaatio

- [docs/architecture.md](docs/architecture.md) — arkkitehtuuri, taitotasot, ääni- ja mikrofoniputki
- [AGENTS.md](AGENTS.md) — kehitys- ja varmistusohjeet agenttisessioita varten
