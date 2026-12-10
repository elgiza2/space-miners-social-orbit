--
-- PostgreSQL database dump
--

\restrict QK4e1VOVjIaDcOzhO69ozYGW3oRf6VtHkm8aF5XHQ6fTi7Y027Ng7spIoXQRNTh

-- Dumped from database version 17.12
-- Dumped by pg_dump version 17.12

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Data for Name: pvp_characters; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.pvp_characters (id, key, name, title, rarity, price_ton, speed_mod, hp_mod, color, sort_order, created_at, updated_at) VALUES ('078708b3-255e-4c19-abbc-bb2ed0edcc19', 'striker', 'Striker', 'Assault Veteran', 'common', 0, 1.00, 1.00, '#ef4444', 1, '2026-12-10 01:25:36.982387+00', '2026-12-10 01:25:36.982387+00');
INSERT INTO public.pvp_characters (id, key, name, title, rarity, price_ton, speed_mod, hp_mod, color, sort_order, created_at, updated_at) VALUES ('c6d16923-785c-4f25-b64c-644c5dfee66a', 'ghost', 'Ghost', 'Silent Blade', 'rare', 1.5, 1.12, 0.92, '#a855f7', 2, '2026-12-10 01:25:36.982387+00', '2026-12-10 01:25:36.982387+00');
INSERT INTO public.pvp_characters (id, key, name, title, rarity, price_ton, speed_mod, hp_mod, color, sort_order, created_at, updated_at) VALUES ('6e5a6715-c666-465a-bdc0-3a73ac1dc4cb', 'valkyrie', 'Valkyrie', 'Cyber Ace', 'epic', 3.0, 1.06, 1.05, '#22d3ee', 3, '2026-12-10 01:25:36.982387+00', '2026-12-10 01:25:36.982387+00');
INSERT INTO public.pvp_characters (id, key, name, title, rarity, price_ton, speed_mod, hp_mod, color, sort_order, created_at, updated_at) VALUES ('52859acb-405e-4be0-a502-5812e62eec92', 'sandstorm', 'Sandstorm', 'Iron Bulwark', 'legendary', 5.0, 0.90, 1.35, '#f59e0b', 4, '2026-12-10 01:25:36.982387+00', '2026-12-10 01:25:36.982387+00');


--
-- Data for Name: pvp_weapons; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.pvp_weapons (key, name, rarity, damage, fire_rate_ms, bullet_speed, spread, pellets, range_px, price_ton, is_default, color, sort_order, created_at) VALUES ('pistol', 'Recruit Pistol', 'common', 14, 320, 460, 0.02, 1, 560, 0, true, '#93c5fd', 1, '2026-12-10 01:25:36.961659+00');
INSERT INTO public.pvp_weapons (key, name, rarity, damage, fire_rate_ms, bullet_speed, spread, pellets, range_px, price_ton, is_default, color, sort_order, created_at) VALUES ('smg', 'Nano SMG', 'common', 9, 130, 500, 0.09, 1, 480, 0, true, '#a7f3d0', 2, '2026-12-10 01:25:36.961659+00');
INSERT INTO public.pvp_weapons (key, name, rarity, damage, fire_rate_ms, bullet_speed, spread, pellets, range_px, price_ton, is_default, color, sort_order, created_at) VALUES ('shotgun', 'Void Shotgun', 'rare', 8, 620, 420, 0.26, 6, 300, 0.35, false, '#fbbf24', 3, '2026-12-10 01:25:36.961659+00');
INSERT INTO public.pvp_weapons (key, name, rarity, damage, fire_rate_ms, bullet_speed, spread, pellets, range_px, price_ton, is_default, color, sort_order, created_at) VALUES ('rifle', 'Pulse Rifle', 'rare', 17, 180, 620, 0.05, 1, 700, 0.5, false, '#f472b6', 4, '2026-12-10 01:25:36.961659+00');
INSERT INTO public.pvp_weapons (key, name, rarity, damage, fire_rate_ms, bullet_speed, spread, pellets, range_px, price_ton, is_default, color, sort_order, created_at) VALUES ('sniper', 'Orbit Sniper', 'epic', 62, 1100, 980, 0.0, 1, 1200, 0.9, false, '#22d3ee', 5, '2026-12-10 01:25:36.961659+00');
INSERT INTO public.pvp_weapons (key, name, rarity, damage, fire_rate_ms, bullet_speed, spread, pellets, range_px, price_ton, is_default, color, sort_order, created_at) VALUES ('minigun', 'Titan Minigun', 'epic', 7, 60, 540, 0.13, 1, 520, 1.2, false, '#fb7185', 6, '2026-12-10 01:25:36.961659+00');
INSERT INTO public.pvp_weapons (key, name, rarity, damage, fire_rate_ms, bullet_speed, spread, pellets, range_px, price_ton, is_default, color, sort_order, created_at) VALUES ('plasma', 'Plasma Lance', 'legendary', 30, 240, 760, 0.02, 2, 820, 2.0, false, '#c084fc', 7, '2026-12-10 01:25:36.961659+00');
INSERT INTO public.pvp_weapons (key, name, rarity, damage, fire_rate_ms, bullet_speed, spread, pellets, range_px, price_ton, is_default, color, sort_order, created_at) VALUES ('railgun', 'TON Railgun', 'legendary', 85, 900, 1400, 0.0, 1, 1400, 3.5, false, '#facc15', 8, '2026-12-10 01:25:36.961659+00');


--
-- Data for Name: servers; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active, created_at, updated_at) VALUES ('df2998b0-424e-464d-b108-feea0b92966a', 'Nano Core', 'server-1', 3.00000000, 'common', 6, 3, 0.01150000, 0.03450000, true, '2026-12-10 01:25:36.731021+00', '2026-12-10 01:25:37.151778+00');
INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active, created_at, updated_at) VALUES ('ad20d868-29e7-441e-91b8-c4bf53730705', 'Spark Node', 'server-2', 5.00000000, 'common', 9, 5, 0.01920000, 0.05750000, true, '2026-12-10 01:25:36.731021+00', '2026-12-10 01:25:37.151778+00');
INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active, created_at, updated_at) VALUES ('057850df-4bf8-4feb-b368-976deeab2c7b', 'Pulse Unit', 'server-3', 8.00000000, 'common', 12, 7, 0.03070000, 0.09200000, true, '2026-12-10 01:25:36.731021+00', '2026-12-10 01:25:37.151778+00');
INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active, created_at, updated_at) VALUES ('8b549c08-18ef-4b86-abc9-7afa1191c523', 'Vortex Hub', 'server-4', 12.00000000, 'rare', 17, 10, 0.04600000, 0.13800000, true, '2026-12-10 01:25:36.731021+00', '2026-12-10 01:25:37.151778+00');
INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active, created_at, updated_at) VALUES ('070ccf7e-43b8-476d-bc57-75c4c82c61fa', 'Blaze Engine', 'server-1', 18.00000000, 'rare', 23, 15, 0.06900000, 0.20700000, true, '2026-12-10 01:25:36.731021+00', '2026-12-10 01:25:37.151778+00');
INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active, created_at, updated_at) VALUES ('d1257fc8-1bcf-4844-b179-7a25ea5ee2f1', 'Storm Rack', 'server-2', 25.00000000, 'rare', 29, 18, 0.09580000, 0.28750000, true, '2026-12-10 01:25:36.731021+00', '2026-12-10 01:25:37.151778+00');
INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active, created_at, updated_at) VALUES ('57676056-7398-42ab-a9f7-a67ad9aa4e33', 'Titan Frame', 'server-3', 40.00000000, 'epic', 40, 25, 0.15330000, 0.46000000, true, '2026-12-10 01:25:36.731021+00', '2026-12-10 01:25:37.151778+00');
INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active, created_at, updated_at) VALUES ('6cf83cf7-0df4-4e3f-a83d-d803afca787a', 'Phantom Grid', 'server-4', 60.00000000, 'epic', 52, 30, 0.23000000, 0.69000000, true, '2026-12-10 01:25:36.731021+00', '2026-12-10 01:25:37.151778+00');
INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active, created_at, updated_at) VALUES ('30712283-9a8a-41fe-a3a4-8d05fd5cc4f3', 'Nova Cluster', 'server-1', 85.00000000, 'epic', 63, 40, 0.32580000, 0.97750000, true, '2026-12-10 01:25:36.731021+00', '2026-12-10 01:25:37.151778+00');
INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active, created_at, updated_at) VALUES ('04a23391-ff69-43ab-9088-1a459cbe3db8', 'Hyper Matrix', 'server-2', 120.00000000, 'legendary', 81, 50, 0.46000000, 1.38000000, true, '2026-12-10 01:25:36.731021+00', '2026-12-10 01:25:37.151778+00');
INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active, created_at, updated_at) VALUES ('fab370f9-041a-4f00-8212-d429fe02f930', 'Quantum Forge', 'server-3', 180.00000000, 'legendary', 98, 65, 0.69000000, 2.07000000, true, '2026-12-10 01:25:36.731021+00', '2026-12-10 01:25:37.151778+00');
INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active, created_at, updated_at) VALUES ('cc5f1c44-b819-483a-b823-ace68817071e', 'Omega Tower', 'server-4', 250.00000000, 'legendary', 115, 80, 0.95830000, 2.87500000, true, '2026-12-10 01:25:36.731021+00', '2026-12-10 01:25:37.151778+00');
INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active, created_at, updated_at) VALUES ('47158491-bf10-46d5-af01-5387509bfba5', 'Eclipse Vault', 'server-1', 350.00000000, 'legendary', 138, 95, 1.34170000, 4.02500000, true, '2026-12-10 01:25:36.731021+00', '2026-12-10 01:25:37.151778+00');
INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active, created_at, updated_at) VALUES ('15b782c3-119e-4e6b-ab8c-a281331e85e8', 'Infinity Core', 'server-2', 450.00000000, 'legendary', 173, 110, 1.72500000, 5.17500000, true, '2026-12-10 01:25:36.731021+00', '2026-12-10 01:25:37.151778+00');
INSERT INTO public.servers (id, name, image_url, price_ton, rarity, mining_boost, attack_boost, ton_mining_rate, usdt_mining_rate, is_active, created_at, updated_at) VALUES ('6369d81a-599b-4634-bea4-0fc4b994753b', 'Genesis Prime', 'server-3', 500.00000000, 'legendary', 230, 150, 1.91670000, 5.75000000, true, '2026-12-10 01:25:36.731021+00', '2026-12-10 01:25:37.151778+00');


--
-- Data for Name: staking_plans; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.staking_plans (id, name, currency, duration_days, apr, min_amount, max_amount, early_exit_fee_pct, is_active, sort_order, created_at, updated_at) VALUES ('8b54b4c2-c1ce-4eb5-8f83-fe5b991d4907', 'TON Flex Bond', 'ton', 7, 18, 0.5, NULL, 25, true, 1, '2026-12-10 01:25:36.999304+00', '2026-12-10 01:25:36.999304+00');
INSERT INTO public.staking_plans (id, name, currency, duration_days, apr, min_amount, max_amount, early_exit_fee_pct, is_active, sort_order, created_at, updated_at) VALUES ('9caa5c2c-b1e3-4848-89bd-13dcdc36ee78', 'TON Growth Bond', 'ton', 30, 42, 1, NULL, 20, true, 2, '2026-12-10 01:25:36.999304+00', '2026-12-10 01:25:36.999304+00');
INSERT INTO public.staking_plans (id, name, currency, duration_days, apr, min_amount, max_amount, early_exit_fee_pct, is_active, sort_order, created_at, updated_at) VALUES ('6a48b062-4081-4aab-b582-1d532a35e762', 'TON Elite Bond', 'ton', 90, 90, 3, NULL, 15, true, 3, '2026-12-10 01:25:36.999304+00', '2026-12-10 01:25:36.999304+00');
INSERT INTO public.staking_plans (id, name, currency, duration_days, apr, min_amount, max_amount, early_exit_fee_pct, is_active, sort_order, created_at, updated_at) VALUES ('806e24c1-81aa-4e21-b8fa-790fa5a48b91', 'NOVA Flex Bond', 'siri', 7, 60, 1000, NULL, 25, true, 4, '2026-12-10 01:25:36.999304+00', '2026-12-10 01:25:36.999304+00');
INSERT INTO public.staking_plans (id, name, currency, duration_days, apr, min_amount, max_amount, early_exit_fee_pct, is_active, sort_order, created_at, updated_at) VALUES ('716e7f3f-25e9-4e57-a9eb-8e6bc26ace2e', 'NOVA Growth Bond', 'siri', 30, 140, 5000, NULL, 20, true, 5, '2026-12-10 01:25:36.999304+00', '2026-12-10 01:25:36.999304+00');
INSERT INTO public.staking_plans (id, name, currency, duration_days, apr, min_amount, max_amount, early_exit_fee_pct, is_active, sort_order, created_at, updated_at) VALUES ('e1c5363a-5847-4a73-bb25-407ca4a7e57e', 'NOVA Elite Bond', 'siri', 90, 300, 20000, NULL, 15, true, 6, '2026-12-10 01:25:36.999304+00', '2026-12-10 01:25:36.999304+00');


--
-- Data for Name: tasks; Type: TABLE DATA; Schema: public; Owner: -
--

INSERT INTO public.tasks (id, title, description, reward_amount, reward_type, task_type, link, is_active, created_at, updated_at, verification_type, is_pinned) VALUES ('e88bc0b5-5f19-4784-a25b-acf84b64c153', 'Join our Community', '', 100.0000, 'siri', 'link', 'https://t.me/noveall', true, '2026-12-10 01:25:37.018342+00', '2026-12-10 01:25:37.264462+00', 'auto', false);


--
-- PostgreSQL database dump complete
--

\unrestrict QK4e1VOVjIaDcOzhO69ozYGW3oRf6VtHkm8aF5XHQ6fTi7Y027Ng7spIoXQRNTh

