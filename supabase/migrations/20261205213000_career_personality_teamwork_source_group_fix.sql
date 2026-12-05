-- Keep source diversity tied to the actual verified Career Objective event, not its underlying metric category.
begin;

update private.caleris_driver_personality_evidence_rules_v1
set source_group='career_progression'
where rule_key='team_contribution_objective'
  and rule_version='personality-v1.0.0';

commit;
