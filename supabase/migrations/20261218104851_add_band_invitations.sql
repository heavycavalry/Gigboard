create table public.band_invitations
(
    id          uuid primary key     default gen_random_uuid(),
    band_id     uuid        not null
        references public.bands (id)
            on delete cascade,
    invited_by  uuid        not null,
    email       text        not null,
    role        text        not null default 'member'
        check (role in ('admin', 'member')),
    token_hash  text        not null unique,
    expires_at  timestamptz not null,
    accepted_at timestamptz,
    status      text        not null default 'pending',
    created_at  timestamptz not null default now(),

    constraint band_invitations_invited_by_band_fk
        foreign key (invited_by, band_id)
            references public.band_members (id, band_id)
            on delete cascade,

    constraint band_invitations_band_email_unique
        unique (band_id, email),

    constraint band_invitations_status_check
        check (
            (status = 'pending' and accepted_at is null)
                or
            (status = 'accepted' and accepted_at is not null)
            )
);

-- Index for finding pending invitations by email.
create index idx_band_invitations_email_pending
    on public.band_invitations (email)
    where status = 'pending';
