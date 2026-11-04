-- Supabase 프로젝트의 SQL Editor에 이 내용을 그대로 붙여넣고 Run 버튼을 누르세요.

create table entries (
  id bigint generated always as identity primary key,
  title text not null,
  author text,
  thumbnail text,
  reviewer text not null,
  rating numeric(2,1) not null,
  review text,
  created_at timestamptz default now()
);

alter table entries enable row level security;

create policy "누구나 읽기 가능"
on entries for select
using (true);

create policy "누구나 쓰기 가능"
on entries for insert
with check (true);

create policy "delete_own_entries"
on entries for delete
using (true);

create policy "update_own_entries"
on entries for update
using (true)
with check (true);

-- 리뷰에 남기는 공감/웃음 반응
create table reactions (
  id bigint generated always as identity primary key,
  entry_id bigint not null references entries(id) on delete cascade,
  reactor text not null,
  emoji text not null,
  created_at timestamptz default now(),
  unique(entry_id, reactor, emoji)
);

alter table reactions enable row level security;

create policy "누구나 읽기 가능"
on reactions for select
using (true);

create policy "누구나 쓰기 가능"
on reactions for insert
with check (true);

create policy "delete_own_reactions"
on reactions for delete
using (true);

-- 리뷰에 남기는 답글(대댓글)
create table replies (
  id bigint generated always as identity primary key,
  entry_id bigint not null references entries(id) on delete cascade,
  replier text not null,
  text text not null,
  created_at timestamptz default now()
);

alter table replies enable row level security;

create policy "누구나 읽기 가능"
on replies for select
using (true);

create policy "누구나 쓰기 가능"
on replies for insert
with check (true);

create policy "delete_own_replies"
on replies for delete
using (true);

-- ======================================================
-- 이미 entries 테이블이 있다면 (기존 서비스 운영 중이라면),
-- 아래 내용만 SQL Editor에 추가로 붙여넣고 실행하세요.
-- ======================================================

-- "읽은 날짜"를 저장해서 연도별로 책을 모아볼 수 있게 해줘요.
alter table entries add column if not exists read_date date;

-- "이름 일치 시 삭제 버튼" 기능을 쓰려면 삭제 권한도 열어줘야 해요.
-- 주의: 이름은 로그인 없이 그냥 텍스트라서, 이 정책은 "이름이 같으면 지울 수 있다"를
-- DB 차원에서 강제하지 못해요. 앱에서는 내 이름과 일치할 때만 삭제 버튼을 보여주지만,
-- 이 정책 자체는 누구나(익명 키로) 어떤 행이든 지울 수 있게 허용하는 것입니다.
-- 이미 같은 이름의 정책이 있다면 아래 drop 줄의 주석을 해제하고 먼저 실행하세요.
-- drop policy "delete_own_entries" on entries;
create policy "delete_own_entries"
on entries for delete
using (true);

-- "수정하기" 기능을 쓰려면 수정(update) 권한도 열어줘야 해요. 삭제 정책과 같은 이유로,
-- 이것도 "이름이 같으면 고칠 수 있다"를 DB가 강제하는 게 아니라 앱 UI에서만 막는 거예요.
-- drop policy "update_own_entries" on entries;
create policy "update_own_entries"
on entries for update
using (true)
with check (true);

-- 별점 반개(3.5, 4.5 등)를 저장하려면 rating 컬럼을 정수에서 소수로 바꿔야 해요.
alter table entries alter column rating type numeric(2,1) using rating::numeric(2,1);

-- 리뷰 없이 별점/날짜만으로도 책을 등록할 수 있게 하려면 review 필수 제약을 풀어줘야 해요.
alter table entries alter column review drop not null;

-- 리뷰에 공감/웃음 반응, 답글 기능을 쓰려면 아래 두 테이블을 새로 만들어야 해요.
create table if not exists reactions (
  id bigint generated always as identity primary key,
  entry_id bigint not null references entries(id) on delete cascade,
  reactor text not null,
  emoji text not null,
  created_at timestamptz default now(),
  unique(entry_id, reactor, emoji)
);
alter table reactions enable row level security;
create policy "누구나 읽기 가능" on reactions for select using (true);
create policy "누구나 쓰기 가능" on reactions for insert with check (true);
create policy "delete_own_reactions" on reactions for delete using (true);

create table if not exists replies (
  id bigint generated always as identity primary key,
  entry_id bigint not null references entries(id) on delete cascade,
  replier text not null,
  text text not null,
  created_at timestamptz default now()
);
alter table replies enable row level security;
create policy "누구나 읽기 가능" on replies for select using (true);
create policy "누구나 쓰기 가능" on replies for insert with check (true);
create policy "delete_own_replies" on replies for delete using (true);

-- 이달의 모임 날짜 투표/확정 기능. month는 'YYYY-MM' 형식으로 후보를 해당 월로 묶어줘요.
create table if not exists meetup_polls (
  id bigint generated always as identity primary key,
  month text not null,
  candidate_date date not null,
  proposer text not null,
  confirmed boolean not null default false,
  created_at timestamptz default now(),
  unique(month, candidate_date)
);
alter table meetup_polls enable row level security;
create policy "누구나 읽기 가능" on meetup_polls for select using (true);
create policy "누구나 쓰기 가능" on meetup_polls for insert with check (true);
create policy "meetup_polls_update" on meetup_polls for update using (true) with check (true);
create policy "meetup_polls_delete" on meetup_polls for delete using (true);

create table if not exists meetup_votes (
  id bigint generated always as identity primary key,
  poll_id bigint not null references meetup_polls(id) on delete cascade,
  voter text not null,
  created_at timestamptz default now(),
  unique(poll_id, voter)
);
alter table meetup_votes enable row level security;
create policy "누구나 읽기 가능" on meetup_votes for select using (true);
create policy "누구나 쓰기 가능" on meetup_votes for insert with check (true);
create policy "meetup_votes_delete" on meetup_votes for delete using (true);

-- "책등만 읽은 책"(위시리스트). 다른 테이블과 같은 이유로 이름 일치 삭제는 앱 UI에서만 막아요.
create table if not exists wishlist (
  id bigint generated always as identity primary key,
  title text not null,
  author text,
  thumbnail text,
  adder text not null,
  memo text,
  created_at timestamptz default now()
);
alter table wishlist enable row level security;
create policy "wishlist_select" on wishlist for select using (true);
create policy "wishlist_insert" on wishlist for insert with check (true);
create policy "wishlist_delete" on wishlist for delete using (true);
