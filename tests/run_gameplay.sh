#!/usr/bin/env bash
# Run gameplay/worldgen regressions. Import project before running.
set -euo pipefail
cd "$(dirname "$0")/.."
group="${1:-all}"
logdir="${GAMEPLAY_LOG_DIR:-gameplay-test-logs}"
mkdir -p "$logdir"
case "$group" in
  colonist-v2) tests=(scaffold_test colonist_v2_gameplay_test colonist_movement_test colonist_path_avoidance_test colonist_profile_test colony_ai_test worker_jobs_test controls_test camera_controls_test) ;;
  terrain) tests=(environment_test settlement_test wood_voxel_test terrain_atlas_test world_save_test scaffold_test dig_depth_test mining_refinement_test mining_support_camera_test mining_jobs_test builder_jobs_test selection_concurrency_test controls_test) ;;
  economy) tests=(quest_catalog_test haven_intelligence_test settlement_progression_test event_director_test environment_test settlement_test equipment_progression_test colony_simulation_test controls_test resource_conservation_test resource_logistics_test hauling_queue_test woodcut_stockpile_test wood_delivery_test wood_blueprint_test house_shell_test) ;;
  worldgen) tests=(environment_test wood_voxel_test world_generation_v2_test voxel_world_test world_save_test saved_world_cache_test water_blocks_test chunk_mesh_test terrain_decor_test tree_batching_test terrain_atlas_test) ;;
  progression) tests=(quest_catalog_test equipment_progression_test colonist_v2_gameplay_test colonist_profile_test controls_test hauling_queue_test resource_conservation_test resource_logistics_test world_generation_v2_test terrain_atlas_test) ;;
  all) tests=(quest_catalog_test haven_intelligence_test settlement_progression_test event_director_test environment_test settlement_test wood_voxel_test equipment_progression_test scaffold_test world_generation_v2_test voxel_world_test world_save_test saved_world_cache_test water_blocks_test chunk_mesh_test terrain_decor_test tree_batching_test terrain_atlas_test colonist_v2_gameplay_test colony_simulation_test colony_ai_test colonist_movement_test colonist_path_avoidance_test worker_jobs_test colonist_profile_test role_and_mine_tool_test dig_depth_test mining_refinement_test mining_support_camera_test mining_jobs_test builder_jobs_test selection_concurrency_test controls_test camera_controls_test ui_layout_test resource_conservation_test resource_logistics_test hauling_queue_test woodcut_stockpile_test wood_delivery_test wood_blueprint_test house_shell_test beacon_test) ;;
  *) echo "Usage: bash tests/run_gameplay.sh [colonist-v2|terrain|economy|worldgen|progression|all]" >&2; exit 2 ;;
esac
report="$logdir/summary.md"
printf '# Gameplay validation — %s\n\n| Test | Result |\n|---|---|\n' "$group" > "$report"
failed=0
passed=0
for test in "${tests[@]}"; do
  echo "::group::$test"
  command=(timeout 180 "${GODOT_BIN:-godot}" --headless --path . --script "res://tests/$test.gd")
  # MultiMesh transforms and AABB round-trips need a real rendering backend.
  if [[ "$test" == tree_batching_test ]]; then
    command=(env LIBGL_ALWAYS_SOFTWARE=1 timeout 180 xvfb-run -a "${GODOT_BIN:-godot}" --display-driver x11 --rendering-method gl_compatibility --audio-driver Dummy --path . --script "res://tests/$test.gd")
  fi
  if "${command[@]}" 2>&1 | tee "$logdir/$test.log"; then
    if grep -Eq 'SCRIPT ERROR:|ERROR:|FAIL' "$logdir/$test.log"; then result=FAIL; else result=PASS; fi
  else
    result=FAIL
  fi
  echo "::endgroup::"
  printf '| %s | %s |\n' "$test" "$result" >> "$report"
  if [[ "$result" == PASS ]]; then passed=$((passed+1)); else failed=$((failed+1)); fi
done
printf '\nPassed: %d / %d. Failed: %d.\n' "$passed" "${#tests[@]}" "$failed" >> "$report"
cat "$report"
if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then cat "$report" >> "$GITHUB_STEP_SUMMARY"; fi
(( failed == 0 ))
