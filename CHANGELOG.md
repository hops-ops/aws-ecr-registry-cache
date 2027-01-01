# Changelog

## Unreleased

- Adds `repositoryCreationTemplates` for prefixes without a pull-through cache rule, such as `ROOT`.
- Adds `enhancedScanning.defaultRule`; `false` states a registry with enhanced scanning on and no scanning rule.

## v0.1.0

- Initial release of the AWS ECR registry cache configuration.
- Adds pull-through cache rules for ECR upstream registries.
- Supports optional repository creation templates and enhanced scanning.
