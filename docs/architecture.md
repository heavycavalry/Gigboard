# Gigboard – dokumentacja architektury i MVP
**Wersja:** 0.1  
**Data:** 17 grudnia 2026  
**Status:** projekt funkcjonalny – przed implementacją backendu

## 1. Cel i zakres projektu

Gigboard to aplikacja do zarządzania zespołem muzycznym, terminami, próbami, zgłoszeniami koncertowymi, zadaniami i materiałami zespołu. Pierwszym zespołem korzystającym z aplikacji będzie Kryvoda, ale architektura od początku ma obsługiwać wiele zespołów (multi-tenant). Nazwa zespołu nie może być zahardkodowana w logice aplikacji.

Projekt nie jest CRM-em sprzedażowym. Nie zakładamy rozbudowanego zarządzania klientami ani procesów sprzedażowych.

### Główne moduły MVP
- konta użytkowników, zespoły i członkostwa;
- profil zespołu, gatunki, linki i materiały;
- wspólna baza wydarzeń oraz zgłoszenia zespołów;
- kalendarz;
- propozycje i zatwierdzanie prób;
- zadania i przypomnienia;
- powiadomienia in-app i e-mail;
- ręcznie uruchamiane wyszukiwanie festiwali z pomocą AI.

### Funkcje odłożone na później
- aplikacja mobilna;
- powiadomienia push;
- panel konfiguracji uprawnień true/false według roli;
- integracja z Google Calendar;
- integracja z pocztą e-mail;
- automatyczne przypisywanie korespondencji do zgłoszeń;
- merch, magazyn i finanse;
- odtwarzanie/wykorzystanie MP3 przy planowaniu prób;
- rozbudowany audyt aktywności.

## 2. Stack technologiczny

### Web – MVP
- React + TypeScript + Vite;
- React Router;
- TanStack Query;
- React Hook Form + Zod;
- Supabase (Postgres, Auth, Storage, RLS);
- Vitest + React Testing Library;
- Playwright.

Wybór Tailwind vs CSS Modules pozostaje otwarty.

### Mobile – później
- React Native + Expo + TypeScript;
- Expo Router;
- TanStack Query;
- ten sam backend Supabase.

### AI
Claude Code CLI jako narzędzie wspierające pracę nad kodem. Instrukcje projektu i konwencje powinny być opisane w `CLAUDE.md`.

## 3. Zasady architektoniczne

1. **Multi-tenant:** dane operacyjne są przypisane do zespołu (`band_id`) i izolowane.
2. **Uprawnienia po stronie backendu:** interfejs nie jest granicą bezpieczeństwa; Supabase RLS musi egzekwować dostęp.
3. **Oddzielenie konta od członkostwa:** użytkownik może należeć do wielu zespołów; członek zespołu może jeszcze nie mieć konta.
4. **Historia zamiast destrukcyjnego usuwania tam, gdzie ma to sens:** np. członkostwo muzyka może zostać oznaczone jako nieaktywne.
5. **Brak wymuszonych powiązań:** zadanie może być samodzielne i nie musi wskazywać koncertu, próby ani zgłoszenia.
6. **AI nie zmienia automatycznie profilu zespołu ani nie wysyła zgłoszeń.**
7. **Nieznane dane pozostają nieznane:** AI nie może wymyślać deadline’ów, dat ani linków.

## 4. Model domeny i proponowane tabele

To logiczny model danych do dalszego dopracowania przed migracjami SQL. Typy i ograniczenia należy zweryfikować podczas implementacji.

### 4.1 Użytkownicy, zespoły i członkowie

**`profiles`**
- `id` – UUID, PK, powiązane z `auth.users.id`;
- `display_name`;
- `created_at`.

**`bands`**
- `id` – UUID, PK;
- `name`;
- `created_at`.

Tabela zawiera tylko podstawowe dane zespołu. Nie dodajemy lokalizacji zespołu ani opisu promocyjnego.

**`band_profiles`**
- `band_id` – PK/FK do `bands`;
- `description`;
- `bio`;
- `created_at`, `updated_at`.

**`band_genres`**
- `id`;
- `band_id`;
- `genre`.

Gatunki są osobnymi rekordami. Administrator ręcznie kontroluje profil muzyczny.

**`band_links`**
- `id`;
- `band_id`;
- `label`;
- `url`;
- opcjonalnie `link_type`.

**`band_assets`**
- `id`;
- `band_id`;
- `name`;
- `asset_type` (np. EPK, photo, logo, rider, stage_plot, audio, document);
- `storage_path`;
- opcjonalnie `mime_type`, `file_size`, `created_by`;
- `created_at`, `updated_at`.

Pliki przechowujemy w Supabase Storage, a w bazie ich metadane. Linki zewnętrzne przechowuje `band_links`.

**`band_members`**
- `id`;
- `band_id`;
- `user_id` – nullable FK do `profiles`;
- `name`;
- `email` – nullable;
- `phone` – nullable;
- `role` – `admin` / `member`;
- `status` – `active` / `inactive`;
- `joined_at`, `left_at`, `created_at`.

Jeden użytkownik może mieć różne role w różnych zespołach. Jeden zespół może mieć wielu administratorów. Kontakt należy do członkostwa w zespole, nie do globalnego profilu.

**`member_instruments`**
- `id`;
- `band_member_id`;
- `instrument`.

Jeden członek może mieć wiele instrumentów/funkcji.

### 4.2 Wydarzenia i zgłoszenia

**`events`** – wspólna baza wydarzeń, niezależna od zespołu:
- `id`;
- `name`;
- `edition`;
- `start_date`, `end_date`;
- `city`, `country`, `venue`;
- `website`, `application_url`;
- `description`;
- `created_at`.

Każda edycja wydarzenia jest osobnym rekordem. Wydarzenie nie jest przypisane na stałe do jednego zespołu.

**`applications`** – zgłoszenie zespołu na konkretną edycję:
- `id`;
- `event_id`;
- `band_id`;
- `status`: `draft`, `to_submit`, `sent`, `accepted`, `rejected`, `cancelled`;
- `submitted_at`;
- `performance_date`, `performance_time`;
- `fee`;
- `notes`;
- `created_at`.

Wstępnie rozważane ograniczenie unikalności `(event_id, band_id)` – do potwierdzenia przed migracją.

**`application_contacts`** – historia kontaktu dotyczącego zgłoszenia:
- `id`;
- `application_id`;
- `contact_type`: `email`, `facebook`, `phone`, `other`;
- `direction`: `outgoing`, `incoming`;
- `contact_date`;
- `subject` – nullable;
- `description`;
- `created_by`.

W MVP wpisy dodawane ręcznie. Późniejsza integracja z pocztą jest poza zakresem.

### 4.3 Sugestie AI

**`ai_suggestions`**
- `id`;
- `band_id`;
- `event_id` – nullable;
- `suggested_event_data` – JSONB, nullable;
- `match_score` – 0–100;
- `match_explanation`;
- `status`: `pending`, `accepted`, `rejected`, `dismissed`;
- `created_at`.

AI może zasugerować wydarzenie, którego jeszcze nie ma w `events`. Po akceptacji można utworzyć wydarzenie i powiązać sugestię. Następnie administrator może utworzyć zgłoszenie. AI nie wysyła go automatycznie.

Wyszukiwanie w MVP uruchamiane ręcznie. Wyniki: 10 najlepiej dopasowanych, sortowanych po Match Score, z możliwością pobrania kolejnej porcji bez powtórek. Lokalizacja: jeden lub wiele krajów albo brak ograniczenia. Źródła i poziom potwierdzenia danych muszą być widoczne.

**AI Match Score** ocenia dopasowanie muzyczne i profil festiwalu, nie szanse przyjęcia ani konkurencję. Gatunki zespołu są kontrolowane ręcznie przez administratora. AI może analizować materiały i linki zespołu jako kontekst.

### 4.4 Kalendarz

Nie tworzymy osobnej tabeli kalendarza. Widok kalendarza agreguje:
- wydarzenia i występy zespołu z `events` / `applications`;
- zatwierdzone próby z `rehearsals`.

Widoki: miesiąc, tydzień, dzień i lista nadchodzących wydarzeń. Wydarzenie festiwalowe może trwać kilka dni, a występ zespołu ma osobną datę i godzinę.

Kolory statusów (koncepcja): zielony – potwierdzone koncerty; niebieski – próby; żółty – wysłane zgłoszenia; szary – do zgłoszenia. Propozycje AI mają osobny widok/warstwę, nie są domyślnie mieszane z potwierdzonymi terminami.

Integracja z Google Calendar pozostaje otwarta i nie jest wymagana dla MVP.

### 4.5 Próby – zatwierdzone zasady

Próba nie jest ankietą z wieloma alternatywnymi terminami. **Jedna propozycja = jeden konkretny termin i jedno miejsce.**

- Propozycję może utworzyć każdy aktywny członek zespołu: admin lub member.
- Twórca określa datę, godzinę, czas trwania, miejsce i zapraszane osoby.
- Miejsce może być inne dla każdej próby: wybór z Google Places, ręcznie wpisana nazwa (np. „w domu”) lub link Google Maps; adres jest opcjonalny.
- Odpowiedzi: „Mogę” / „Nie mogę”. Brak odpowiedzi jest osobnym stanem.
- Każda zaproszona osoba ma 48 godzin na odpowiedź.
- Jeśli wszyscy odpowiedzą „Mogę”, próba automatycznie zostaje zatwierdzona i dodana do kalendarza.
- Jeśli choć jedna osoba odpowie „Nie mogę”, propozycja zostaje automatycznie odrzucona.
- Jeśli po 48 godzinach ktoś nie odpowie, propozycja wygasa i nie trafia do kalendarza.
- Admini otrzymują informację, kto odmówił albo kto nie odpowiedział, aby mogli skontaktować się z tą osobą prywatnie.
- Nie wysyłamy członkom publicznej informacji, kto odmówił lub nie odpowiedział.
- Nie ma limitu liczby propozycji.
- Nieudane/wygasłe propozycje nie muszą być eksponowane w historii użytkownika. Minimalny zapis techniczny może być zachowany, jeśli będzie potrzebny do obsługi systemu.
- Po zatwierdzeniu próba trafia do wspólnego kalendarza.

**Proponowane tabele po zmianie modelu:**

`rehearsal_proposals`
- `id`;
- `band_id`;
- `created_by` – FK do `band_members`;
- `title`, `description`;
- `starts_at`, `ends_at`;
- `location_name`, `location_address`, `google_place_id`, `google_maps_url` – nullable;
- `status`: `pending`, `confirmed`, `rejected`, `expired`;
- `expires_at` – ustawiane na 48 godzin od wysłania;
- `created_at`, `closed_at`.

`rehearsal_proposal_participants`
- `id`;
- `proposal_id`;
- `band_member_id`;
- `access_token_hash` – nullable;
- `response`: `yes`, `no` lub brak odpowiedzi (NULL);
- `responded_at` – nullable.

`rehearsal_proposal_instruments`
- `id`;
- `proposal_id`;
- `band_member_id`;
- `instrument`.

Instrumenty potrzebne do konkretnej próby są wybierane osobno dla danego terminu i muzyka. Instrumenty zapisane w profilu członka nie oznaczają automatycznie, że wszystkie są potrzebne na każdej próbie.

`rehearsals`
- `id`;
- `band_id`;
- `proposal_id`;
- `confirmed_by` – system/automatyczny proces lub odpowiednie pole techniczne do ustalenia;
- `confirmed_at`;
- `status`: `scheduled`, `completed`, `cancelled`.

Powyższy schemat jest propozycją logiczną. Szczegóły bezpiecznego dostępu przez tokeny, atomowego zamykania propozycji i automatycznego zatwierdzania trzeba zaprojektować przed implementacją. Tokeny powinny być losowe i trudne do odgadnięcia; w bazie przechowywać hash, nie jawny token.

### 4.6 Zadania

Zadania są samodzielnym modułem. Nie wymagają powiązania z koncertem, zgłoszeniem ani próbą. Przykład: „Zamówić elektronikę do gitary”.

- Każdy członek może tworzyć zadania prywatne i zespołowe – zaakceptowany kierunek dla MVP.
- Zadanie zespołowe może mieć przypisane osoby; szczegółowe zasady przypisywania i edycji trzeba ustalić w domyślnych uprawnieniach MVP.
- Prywatne zadanie jest widoczne dla właściwych osób zgodnie z regułami prywatności.
- Panel administratora z przełącznikami uprawnień `true/false` zależnymi od roli (`admin`/`member`) jest funkcją późniejszą, nie MVP.

**`tasks`**
- `id`;
- `band_id`;
- `title`;
- `description`;
- `status`: `todo`, `in_progress`, `done`;
- `priority`: `low`, `normal`, `high`;
- `due_at` – nullable;
- `created_by` – FK do `band_members`;
- `visibility`: `team`, `private`;
- `created_at`, `updated_at`.

**`task_assignees`**
- `id`;
- `task_id`;
- `band_member_id`.

Relacja pozwala przypisać zadanie jednej lub wielu osobom. Nie oznacza to, że każdy przypisany ma niezależny status wykonania – tę kwestię można doprecyzować, jeśli okaże się potrzebna.

### 4.7 Powiadomienia i przypomnienia

W MVP kanały:
- in-app;
- e-mail.

Push – później, wraz z aplikacją mobilną.

Odbiorcy:
- próby: zaproszeni uczestnicy; administratorzy, gdy wymagane jest ich działanie lub gdy propozycja zostanie odrzucona/wygaśnie;
- zadania: przypisane osoby i twórca zadania;
- zgłoszenia festiwalowe: wyłącznie administratorzy;
- ważne zmiany zespołowe: zależnie od rodzaju zdarzenia.

Przypomnienia o zadaniach:
- dzień przed terminem;
- w dniu terminu;
- po przekroczeniu terminu, jeśli zadanie nadal nie jest wykonane.

Powiadomienia mają być kierowane do właściwych osób, a nie rozsyłane wszystkim.

**Proponowana tabela `notifications`**
- `id`;
- `band_id`;
- `recipient_member_id` lub `recipient_user_id` – wybór modelu zależy od obsługi członków bez kont;
- `type`;
- `title`, `body`;
- `entity_type`, `entity_id` – opcjonalny kontekst;
- `read_at` – nullable;
- `created_at`.

Wysyłkę e-mail i ponawianie zadań w tle należy obsłużyć przez bezpieczny mechanizm serwerowy/kolejkowanie. Nie wykonywać krytycznych powiadomień wyłącznie w przeglądarce.

### 4.8 Uprawnienia – kierunek MVP

Role w członkostwie: `admin` i `member`. Jeden zespół może mieć wielu adminów.

Ustalone:
- statusy zgłoszeń i ich powiadomienia – tylko admini;
- biblioteka: admini dodają/edytują/usuwają, wszyscy członkowie przeglądają/pobierają;
- propozycję próby może utworzyć admin lub member;
- zadania: każdy może tworzyć prywatne i zespołowe.

Do dopracowania przed implementacją:
- czy member może edytować/usuwać każde zadanie zespołowe, czy tylko własne;
- kto może przypisywać zadania innym;
- domyślne uprawnienia do edycji/usuwania prób i innych danych.

Konfigurowalny panel uprawnień według roli, z przełącznikami true/false, jest odłożony na później. RLS musi egzekwować przyjęte reguły.

## 5. Diagram relacji – wersja logiczna

```mermaid
erDiagram
  PROFILES ||--o{ BAND_MEMBERS : has
  BANDS ||--o{ BAND_MEMBERS : includes
  BANDS ||--|| BAND_PROFILES : describes
  BANDS ||--o{ BAND_GENRES : has
  BANDS ||--o{ BAND_LINKS : shares
  BANDS ||--o{ BAND_ASSETS : stores
  BAND_MEMBERS ||--o{ MEMBER_INSTRUMENTS : plays

  EVENTS ||--o{ APPLICATIONS : receives
  BANDS ||--o{ APPLICATIONS : submits
  APPLICATIONS ||--o{ APPLICATION_CONTACTS : tracks

  BANDS ||--o{ AI_SUGGESTIONS : receives
  EVENTS o|--o{ AI_SUGGESTIONS : may_reference

  BANDS ||--o{ REHEARSAL_PROPOSALS : proposes
  BAND_MEMBERS ||--o{ REHEARSAL_PROPOSALS : creates
  REHEARSAL_PROPOSALS ||--o{ REHEARSAL_PROPOSAL_PARTICIPANTS : invites
  BAND_MEMBERS ||--o{ REHEARSAL_PROPOSAL_PARTICIPANTS : responds
  REHEARSAL_PROPOSALS ||--o{ REHEARSAL_PROPOSAL_INSTRUMENTS : needs
  REHEARSAL_PROPOSALS ||--o| REHEARSALS : confirms

  BANDS ||--o{ TASKS : owns
  BAND_MEMBERS ||--o{ TASKS : creates
  TASKS ||--o{ TASK_ASSIGNEES : assigns
  BAND_MEMBERS ||--o{ TASK_ASSIGNEES : receives

  BANDS ||--o{ NOTIFICATIONS : scopes
```

Diagram jest poglądowy: nie przedstawia wszystkich pól, indeksów, polityk RLS ani relacji technicznych.

## 6. Główne przepływy

### 6.1 Zgłoszenie festiwalowe
1. Admin znajduje lub dodaje wydarzenie.
2. Tworzy zgłoszenie zespołu.
3. Aktualizuje status i zapisuje kontakt z organizatorem.
4. Zmiany statusu i istotne przypomnienia trafiają do adminów.

### 6.2 Sugestia AI
1. Admin uruchamia wyszukiwanie.
2. System zbiera wydarzenia i źródła.
3. AI ocenia dopasowanie do profilu zespołu.
4. Admin akceptuje/odrzuca sugestię.
5. Po akceptacji wydarzenie zostaje dodane lub powiązane z bazą.
6. Admin samodzielnie decyduje o utworzeniu i wysłaniu zgłoszenia.

### 6.3 Propozycja próby
1. Członek wybiera konkretną datę, godzinę, miejsce i uczestników.
2. System wysyła zaproszenia i uruchamia 48-godzinny czas odpowiedzi.
3. „Nie mogę” od dowolnej osoby zamyka propozycję jako odrzuconą i informuje adminów, kto odmówił.
4. Wszystkie odpowiedzi „Mogę” zatwierdzają próbę i dodają ją do kalendarza.
5. Brak odpowiedzi po 48 godzinach wygasza propozycję; admini dostają listę osób bez odpowiedzi.
6. Wygasłe/odrzucone propozycje nie muszą być pokazywane w historii użytkownika.

### 6.4 Zadanie
1. Członek tworzy zadanie prywatne lub zespołowe.
2. Ustawia termin, priorytet i przypisane osoby, jeśli dotyczy.
3. System wysyła przypomnienia dzień przed, w dniu terminu i po terminie, dopóki zadanie nie jest wykonane.

## 7. Lista decyzji otwartych

1. CSS Modules czy Tailwind.
2. Dokładne domyślne uprawnienia admin/member do zadań i edycji danych.
3. Czy zadanie przypisane wielu osobom ma jeden wspólny status, czy status per osoba.
4. Czy propozycja próby może być edytowana po wysłaniu; jeśli tak, jakie zmiany wymagają ponownego potwierdzenia.
5. Czy twórca propozycji próby dostaje osobne powiadomienie o odrzuceniu/wygaśnięciu, jeśli nie jest adminem.
6. Dokładny model adresatów powiadomień dla członków bez konta.
7. Bezpieczna implementacja publicznych linków do odpowiedzi na próbę.
8. Ograniczenie unikalności zgłoszenia `(event_id, band_id)`.
9. Czy i kiedy integrujemy Google Calendar.
10. Szczegóły AI: dostawca, limity, źródła, paginacja wyników i koszt działania.

## 8. Plan implementacji

1. **Fundament:** routing, layout, design system, konfiguracja Supabase i środowisk.
2. **Tożsamość i zespoły:** Auth, profiles, bands, band_members, RLS.
3. **Profil i biblioteka:** genres, links, assets, Storage.
4. **Wydarzenia i zgłoszenia:** events, applications, contacts.
5. **Kalendarz:** agregacja wydarzeń, występów i zatwierdzonych prób.
6. **Próby:** propozycje, tokeny, odpowiedzi, reguła 48 godzin, automatyczne zamykanie i kalendarz.
7. **Zadania i powiadomienia:** tasks, assignees, in-app, e-mail, przypomnienia.
8. **AI:** wyszukiwanie wydarzeń, źródła, Match Score, akceptacja sugestii.
9. **Testy i utwardzenie:** Vitest, RTL, Playwright, RLS, bezpieczeństwo i obsługa błędów.

Kolejność może zostać dostosowana do zależności technicznych, ale należy szybko przejść od fundamentów do działających funkcjonalności.

## 9. Aktualny stan projektu

- Projekt Vite + React + TypeScript utworzony.
- `strict: true` ustawione w konfiguracji TypeScript aplikacji i Node.
- ESLint i build przechodziły poprawnie.
- `.gitignore` obejmuje pliki środowiskowe.
- Git zainicjalizowany; wykonano pierwszy commit `chore: initialize Gigboard project`.
- `App.tsx` przeniesiony do `src/app/App.tsx`, `App.css` do `src/styles/App.css`.
- Push do GitHub nie został potwierdzony.
- Struktura katalogów jest rozwijana stopniowo; nie tworzyć pustych modułów na zapas.

## 10. Ważne zasady dalszej pracy

- Nie wracać bez powodu do zatwierdzonych decyzji.
- Oznaczać wyraźnie decyzje zatwierdzone, propozycje i kwestie otwarte.
- Nie rozbudowywać planowania bez potrzeby – przechodzić do implementacji.
- Po większych etapach aktualizować tę dokumentację i numerowane notatki lekcji.
- Przed commitami uruchamiać lint i build.
- Nie traktować pamięci rozmowy jako jedynej kopii zapasowej; przechowywać lokalną kopię dokumentacji i kodu w Git.
