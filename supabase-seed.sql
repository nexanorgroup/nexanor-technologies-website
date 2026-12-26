-- Nexanor Technologies | initial service catalogue
-- Prices are editable suggestions for launch planning, not market averages or binding quotations.
insert into public.service_catalog (slug,name,description,starting_price_ngn,sort_order,is_active) values
('website-development','Website Design & Development','Business websites, landing pages and e-commerce experiences.',45000,1,true),
('software-development','Software Development','Custom business software, management systems and integrations.',85000,2,true),
('application-development','Application Development','Web and mobile application planning, design and development.',95000,3,true),
('cybersecurity','Cybersecurity Solutions','Security review, hardening and risk-reduction support.',55000,4,true),
('ai-automation','AI & Business Automation','AI-enabled assistants and workflow automation.',75000,5,true),
('ui-ux-design','UI/UX & Digital Product Design','Research, wireframes, interfaces and product prototypes.',30000,6,true),
('it-consulting','IT Consulting & Technology Solutions','Technology assessments, planning and implementation guidance.',25000,7,true)
on conflict (slug) do update set name=excluded.name, description=excluded.description, starting_price_ngn=excluded.starting_price_ngn, sort_order=excluded.sort_order;
