# PhotonicAgents

GitHub path: `.github/skills/PhotonicAgents/`.

1. Create the directory in your repository.
2. Add `SKILL.md`, `PhotonicRobotics.qs`, `config.example.json`, and `tests/test_contract.py`.
3. Review `SKILL.md` as the agent instruction entry point. The `.qs` file is a companion declarative contract; it is **not** guaranteed to execute in any QS runtime.
4. Customize hardware and OpenCaw settings only with official device/API documentation.
5. Run `python -m unittest discover -s tests -v` from this directory.

**Not included:** live hardware drivers, real OpenCaw endpoint bindings, laser activation, robotic motor commands or claims of native Copilot registration. Integration with a particular Copilot/GPT runtime requires its documented installation workflow.
