-- Enable Row Level Security on all application tables.

alter table public.profiles
    enable row level security;
alter table public.bands
    enable row level security;
alter table public.band_members
    enable row level security;
alter table public.member_instruments
    enable row level security;
alter table public.band_profiles
    enable row level security;
alter table public.band_links
    enable row level security;
alter table public.band_genres
    enable row level security;
alter table public.band_assets
    enable row level security;
alter table public.events
    enable row level security;
alter table public.applications
    enable row level security;
alter table public.application_contacts
    enable row level security;
alter table public.rehearsal_proposals
    enable row level security;
alter table public.rehearsal_proposal_participants
    enable row level security;
alter table public.rehearsals
    enable row level security;
alter table public.tasks
    enable row level security;
alter table public.task_assignees
    enable row level security;
alter table public.notifications
    enable row level security;
alter table public.band_invitations
    enable row level security;
