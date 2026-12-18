create table public.profiles
(
    id           uuid primary key references auth.users (id) on delete cascade,
    display_name text        not null,
    full_name    text        not null,
    avatar_url   text,
    phone        text,
    created_at   timestamptz not null default now(),
    updated_at   timestamptz not null default now()
);

create table public.bands
(
    id         uuid primary key     default gen_random_uuid(),
    name       text        not null,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);


create table public.band_members
(
    id         uuid primary key     default gen_random_uuid(),
    band_id    uuid        not null references public.bands (id) on delete cascade,
    user_id    uuid        not null references public.profiles (id) on delete cascade,
    role       text        not null default 'member'
        check (role in ('admin', 'member')),
    position   text,
    status     text        not null default 'active'
        check (status in ('active', 'inactive')),

    joined_at  timestamptz not null default now(),
    left_at    timestamptz,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    constraint band_members_band_user_unique
        unique (band_id, user_id),
    constraint band_members_id_band_unique
        unique (id, band_id)
);

create table public.member_instruments
(
    id             uuid primary key default gen_random_uuid(),
    band_member_id uuid not null
        references public.band_members (id) on delete cascade,
    instrument     text not null
);

create table public.band_profiles
(
    id          uuid primary key     default gen_random_uuid(),
    band_id     uuid        not null unique
        references public.bands (id) on delete cascade,
    description text,
    bio         text,
    created_at  timestamptz not null default now(),
    updated_at  timestamptz not null default now()
);

create table public.band_links
(
    id         uuid primary key     default gen_random_uuid(),
    band_id    uuid        not null
        references public.bands (id) on delete cascade,
    platform   text        not null,
    url        text        not null,
    created_at timestamptz not null default now()
);

create table public.band_genres
(
    id         uuid primary key     default gen_random_uuid(),
    band_id    uuid        not null
        references public.bands (id) on delete cascade,
    genre      text        not null,
    created_at timestamptz not null default now(),

    constraint band_genres_band_genre_unique
        unique (band_id, genre)
);

create table public.band_assets
(
    id          uuid primary key     default gen_random_uuid(),
    band_id     uuid        not null
        references public.bands (id) on delete cascade,
    name        text        not null,
    file_path   text        not null,
    file_type   text        not null
        check (file_type in ('photo', 'document', 'audio', 'video', 'other')),
    mime_type   text,
    file_size   bigint,
    uploaded_by uuid        references public.profiles (id) on delete set null,
    created_at  timestamptz not null default now()
);

create table public.events
(
    id              uuid primary key     default gen_random_uuid(),
    name            text        not null,
    year            text
        check (year ~ '^[0-9]{1,4}$'),
    start_date      date,
    end_date        date,
    city            text,
    country         text,
    venue           text,
    website         text,
    application_url text,
    description     text,
    created_at      timestamptz not null default now(),
    updated_at      timestamptz not null default now(),

    constraint events_valid_dates
        check (
            start_date is null
                or end_date is null
                or end_date >= start_date
            )
);

create table public.applications
(
    id               uuid primary key     default gen_random_uuid(),
    event_id         uuid        not null
        references public.events (id) on delete cascade,
    band_id          uuid        not null
        references public.bands (id) on delete cascade,
    status           text        not null default 'draft'
        check (status in (
                          'draft',
                          'to_submit',
                          'sent',
                          'accepted',
                          'rejected',
                          'cancelled'
            )),
    submitted_at     timestamptz,
    performance_date date,
    performance_time time,
    fee              numeric(10, 2),
    notes            text,
    created_at       timestamptz not null default now(),
    updated_at       timestamptz not null default now(),

    constraint applications_event_band_unique
        unique (event_id, band_id)
);

create table public.application_contacts
(
    id                  uuid primary key     default gen_random_uuid(),
    application_id      uuid        not null
        references public.applications (id) on delete cascade,
    contact_type        text        not null
        check (contact_type in ('email', 'facebook', 'phone', 'other')),
    direction           text        not null
        check (direction in ('outgoing', 'incoming')),
    contact_date        timestamptz not null default now(),
    subject             text,
    note                text,
    source              text        not null default 'manual'
        check (source in ('manual', 'email')),
    email_provider      text,
    external_message_id text,
    external_thread_id  text,
    sender_email        text,
    recipient_emails    text[],
    created_by          uuid        references public.profiles (id) on delete set null,
    created_at          timestamptz not null default now()
);


create table public.rehearsal_proposals
(
    id               uuid primary key     default gen_random_uuid(),
    band_id          uuid        not null,
    created_by       uuid        not null,
    title            text        not null default 'Próba',
    description      text,
    starts_at        timestamptz not null,
    ends_at          timestamptz not null,
    location_name    text,
    location_address text,
    google_place_id  text,
    google_maps_url  text,
    status           text        not null default 'pending'
        check (status in (
                          'pending',
                          'confirmed',
                          'rejected',
                          'expired'
            )),
    expires_at       timestamptz not null,
    created_at       timestamptz not null default now(),
    updated_at       timestamptz not null default now(),
    closed_at        timestamptz,

    constraint rehearsal_proposals_valid_time
        check (ends_at > starts_at),

    constraint rehearsal_proposals_band_fk
        foreign key (band_id)
            references public.bands (id)
            on delete cascade,

    constraint rehearsal_proposals_creator_fk
        foreign key (created_by, band_id)
            references public.band_members (id, band_id)
            on delete cascade,

    constraint rehearsal_proposals_id_band_unique
        unique (id, band_id)
);


create table public.rehearsal_proposal_participants
(
    id                 uuid primary key     default gen_random_uuid(),
    proposal_id        uuid        not null,
    band_member_id     uuid        not null,
    band_id            uuid        not null,
    access_token_hash  text        not null unique,
    response           text
        check (response in ('yes', 'no')),

    invited_at         timestamptz not null default now(),
    responded_at       timestamptz,
    updated_at         timestamptz not null default now(),
    participation_type text        not null default 'required'
        check (participation_type in ('required', 'optional')),

    constraint rehearsal_participants_proposal_fk
        foreign key (proposal_id, band_id)
            references public.rehearsal_proposals (id, band_id)
            on delete cascade,

    constraint rehearsal_participants_member_fk
        foreign key (band_member_id, band_id)
            references public.band_members (id, band_id)
            on delete cascade,

    constraint rehearsal_participants_unique
        unique (proposal_id, band_member_id)
);

create table public.rehearsals
(
    id           uuid primary key     default gen_random_uuid(),
    band_id      uuid        not null,
    proposal_id  uuid        not null unique,
    confirmed_at timestamptz not null default now(),
    status       text        not null default 'scheduled'
        check (status in ('scheduled', 'completed', 'cancelled')),
    updated_at   timestamptz not null default now(),

    constraint rehearsals_proposal_fk
        foreign key (proposal_id, band_id)
            references public.rehearsal_proposals (id, band_id)
            on delete cascade
);

create table public.tasks
(
    id          uuid primary key     default gen_random_uuid(),
    band_id     uuid        not null,
    created_by  uuid        not null,
    title       text        not null,
    description text,
    status      text        not null default 'todo'
        check (status in ('todo', 'in_progress', 'done')),
    priority    text        not null default 'normal'
        check (priority in ('low', 'normal', 'high')),
    due_at      timestamptz,
    visibility  text        not null default 'team'
        check (visibility in ('team', 'private')),
    created_at  timestamptz not null default now(),
    updated_at  timestamptz not null default now(),

    constraint tasks_band_fk
        foreign key (band_id)
            references public.bands (id)
            on delete cascade,

    constraint tasks_creator_fk
        foreign key (created_by, band_id)
            references public.band_members (id, band_id)
            on delete cascade,
    constraint tasks_id_band_unique
        unique (id, band_id)
);

create table public.task_assignees
(
    id             uuid primary key     default gen_random_uuid(),
    task_id        uuid        not null,
    band_member_id uuid        not null,
    band_id        uuid        not null,
    assigned_at    timestamptz not null default now(),

    constraint task_assignees_task_fk
        foreign key (task_id, band_id)
            references public.tasks (id, band_id)
            on delete cascade,

    constraint task_assignees_member_fk
        foreign key (band_member_id, band_id)
            references public.band_members (id, band_id)
            on delete cascade,

    constraint task_assignees_unique
        unique (task_id, band_member_id)
);

create table public.notifications
(
    id                  uuid primary key     default gen_random_uuid(),
    band_id             uuid        not null,
    recipient_member_id uuid        not null,
    type                text        not null,
    title               text        not null,
    body                text,
    entity_type         text,
    entity_id           uuid,
    read_at             timestamptz,
    created_at          timestamptz not null default now(),

    constraint notifications_band_fk
        foreign key (band_id)
            references public.bands (id)
            on delete cascade,

    constraint notifications_recipient_fk
        foreign key (recipient_member_id, band_id)
            references public.band_members (id, band_id)
            on delete cascade
);

--INDEXES

-- Band members
-- Speeds up finding all bands a user belongs to.
CREATE INDEX idx_band_members_user_id
    ON public.band_members (user_id);


-- Member instruments
-- Speeds up loading instruments for a specific band member.
CREATE INDEX idx_member_instruments_band_member_id
    ON public.member_instruments (band_member_id);


-- Band links
-- Speeds up loading links for a specific band.
CREATE INDEX idx_band_links_band_id
    ON public.band_links (band_id);


-- Band assets
-- Speeds up loading band assets, newest first.
CREATE INDEX idx_band_assets_band_created
    ON public.band_assets (band_id, created_at DESC);


-- Events
-- Speeds up searching events by start date.
CREATE INDEX idx_events_start_date
    ON public.events (start_date);


-- Applications
-- Speeds up loading applications for a band, newest first.
CREATE INDEX idx_applications_band_created
    ON public.applications (band_id, created_at DESC);


-- Application contacts
-- Speeds up loading contacts for an application, newest first.
CREATE INDEX idx_application_contacts_application_date
    ON public.application_contacts (application_id, contact_date DESC);


-- Rehearsal proposals
-- Speeds up loading rehearsal proposals for a band by start date.
CREATE INDEX idx_rehearsal_proposals_band_starts
    ON public.rehearsal_proposals (band_id, starts_at DESC);


-- Rehearsal proposal participants
-- Speeds up finding rehearsal invitations for a specific band member.
CREATE INDEX idx_rehearsal_participants_member
    ON public.rehearsal_proposal_participants (band_member_id);


-- Tasks
-- Speeds up loading unfinished tasks for a band, ordered by due date.
CREATE INDEX idx_tasks_band_due
    ON public.tasks (band_id, due_at)
    WHERE status != 'done';


-- Task assignees
-- Speeds up finding tasks assigned to a specific band member.
CREATE INDEX idx_task_assignees_member
    ON public.task_assignees (band_member_id);


-- Notifications
-- Speeds up loading unread notifications for a member, newest first.
CREATE INDEX idx_notifications_recipient_created
    ON public.notifications (recipient_member_id, created_at DESC)
    WHERE read_at IS NULL;

