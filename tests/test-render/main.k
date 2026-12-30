_ready_conditions = [
    {type = "Ready", status = "True"},
    {type = "Synced", status = "True"}
]

# One pull-through cache rule with a template, and two templates without a rule,
# one of them under the entry name of the rule.
_xr_with_templates = {
    apiVersion = "aws.hops.ops.com.ai/v1alpha1"
    kind = "ECRRegistryCache"
    metadata.name = "platform"
    metadata.namespace = "default"
    spec = {
        accountId = "123456789012"
        region = "us-east-2"
        rules = [{
            name = "ghcr"
            ecrRepositoryPrefix = "ghcr"
            upstreamRegistryUrl = "ghcr.io"
            repositoryCreationTemplate.enabled = True
        }]
        repositoryCreationTemplates = [
            {name = "root", prefix = "ROOT", appliedFor = ["REPLICATION"]},
            {
                name = "ghcr"
                prefix = "ghcr-mirror"
                appliedFor = ["CREATE_ON_PUSH"]
                description = "Pushed: by CI"
                customRoleArn = "arn:aws:iam::123456789012:role/ecr-template"
                imageTagMutability = "IMMUTABLE_WITH_EXCLUSION"
                imageTagMutabilityExclusionFilter = [{"filter" = "latest*", filterType = "WILDCARD"}]
                encryptionConfiguration = [{encryptionType = "AES256"}]
                lifecyclePolicy = "{}"
                repositoryPolicy = "{}"
                resourceTags = {team = "platform"}
            }
        ]
    }
}

_xr_with_scanning = lambda enhancedScanning: {str:} -> {str:} {
    {
        apiVersion = "aws.hops.ops.com.ai/v1alpha1"
        kind = "ECRRegistryCache"
        metadata = {name = "platform", namespace = "default"}
        spec = {
            accountId = "123456789012"
            region = "us-east-2"
            enhancedScanning = enhancedScanning
            rules = [{name = "ghcr", ecrRepositoryPrefix = "ghcr", upstreamRegistryUrl = "ghcr.io"}]
        }
    }
}

_items = [
    # One PullThroughCacheRule is rendered per rule, including providerConfigRef.kind.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "pull-through-rules-render"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = {
                apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                kind = "ECRRegistryCache"
                metadata.name = "platform"
                metadata.namespace = "default"
                spec = {
                    accountId = "123456789012"
                    region = "us-east-2"
                    providerConfigRef = {
                        name = "aws-prod"
                        kind = "ProviderConfig"
                    }
                    rules = [
                        {
                            name = "ghcr"
                            ecrRepositoryPrefix = "ghcr"
                            upstreamRegistryUrl = "ghcr.io"
                            credentialArn = "arn:aws:secretsmanager:us-east-2:123456789012:secret:ecr-pullthroughcache/ghcr-AbCdEf"
                        },
                        {
                            name = "docker-hub"
                            ecrRepositoryPrefix = "docker-hub"
                            upstreamRegistryUrl = "registry-1.docker.io"
                            credentialArn = "arn:aws:secretsmanager:us-east-2:123456789012:secret:ecr-pullthroughcache/docker-hub-AbCdEf"
                        }
                    ]
                }
            }
            assertResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata.name = "platform-ghcr"
                    spec.providerConfigRef = {
                        name = "aws-prod"
                        kind = "ProviderConfig"
                    }
                    spec.forProvider = {
                        region = "us-east-2"
                        ecrRepositoryPrefix = "ghcr"
                        upstreamRegistryUrl = "ghcr.io"
                        credentialArn = "arn:aws:secretsmanager:us-east-2:123456789012:secret:ecr-pullthroughcache/ghcr-AbCdEf"
                    }
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata.name = "platform-docker-hub"
                    spec.forProvider.ecrRepositoryPrefix = "docker-hub"
                    spec.forProvider.upstreamRegistryUrl = "registry-1.docker.io"
                    spec.forProvider.credentialArn = "arn:aws:secretsmanager:us-east-2:123456789012:secret:ecr-pullthroughcache/docker-hub-AbCdEf"
                }
            ]
        }
    },

    # No-auth upstreams render without credentialArn.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "no-auth-upstreams-render"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = {
                apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                kind = "ECRRegistryCache"
                metadata.name = "platform"
                metadata.namespace = "default"
                spec = {
                    accountId = "123456789012"
                    region = "us-east-2"
                    rules = [
                        {
                            name = "ecr-public"
                            ecrRepositoryPrefix = "ecr-public"
                            upstreamRegistryUrl = "public.ecr.aws"
                        },
                        {
                            name = "kubernetes"
                            ecrRepositoryPrefix = "kubernetes"
                            upstreamRegistryUrl = "registry.k8s.io"
                        },
                        {
                            name = "quay"
                            ecrRepositoryPrefix = "quay"
                            upstreamRegistryUrl = "quay.io"
                        }
                    ]
                }
            }
            assertResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata.name = "platform-ecr-public"
                    spec.forProvider.ecrRepositoryPrefix = "ecr-public"
                    spec.forProvider.upstreamRegistryUrl = "public.ecr.aws"
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata.name = "platform-kubernetes"
                    spec.forProvider.ecrRepositoryPrefix = "kubernetes"
                    spec.forProvider.upstreamRegistryUrl = "registry.k8s.io"
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata.name = "platform-quay"
                    spec.forProvider.ecrRepositoryPrefix = "quay"
                    spec.forProvider.upstreamRegistryUrl = "quay.io"
                }
            ]
        }
    },

    # Repository creation templates default to PULL_THROUGH_CACHE and the rule prefix.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "repository-creation-template-defaults"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = {
                apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                kind = "ECRRegistryCache"
                metadata.name = "platform"
                metadata.namespace = "default"
                spec = {
                    accountId = "123456789012"
                    region = "us-east-2"
                    tags = {
                        team = "platform"
                    }
                    rules = [
                        {
                            name = "ghcr"
                            ecrRepositoryPrefix = "ghcr"
                            upstreamRegistryUrl = "ghcr.io"
                            credentialArn = "arn:aws:secretsmanager:us-east-2:123456789012:secret:ecr-pullthroughcache/ghcr-AbCdEf"
                            repositoryCreationTemplate = {
                                enabled = True
                                imageTagMutability = "MUTABLE"
                                resourceTags = {
                                    Upstream = "ghcr"
                                }
                            }
                        }
                    ]
                }
            }
            assertResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RepositoryCreationTemplate"
                    metadata.name = "platform-ghcr"
                    spec.forProvider = {
                        region = "us-east-2"
                        prefix = "ghcr"
                        appliedFor = ["PULL_THROUGH_CACHE"]
                        imageTagMutability = "MUTABLE"
                        resourceTags = {
                            Upstream = "ghcr"
                        }
                    }
                }
            ]
        }
    },

    # Scanning disabled renders no RegistryScanningConfiguration.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "scanning-disabled"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = {
                apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                kind = "ECRRegistryCache"
                metadata.name = "platform"
                metadata.namespace = "default"
                spec = {
                    accountId = "123456789012"
                    region = "us-east-2"
                    rules = [
                        {
                            name = "kubernetes"
                            ecrRepositoryPrefix = "kubernetes"
                            upstreamRegistryUrl = "registry.k8s.io"
                        }
                    ]
                }
            }
            assertResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata.name = "platform-kubernetes"
                }
            ]
        }
    },

    # Enabling scanning renders ENHANCED scanning with default filters from rule prefixes.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "enhanced-scanning-default-filters"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = {
                apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                kind = "ECRRegistryCache"
                metadata.name = "platform"
                metadata.namespace = "default"
                spec = {
                    accountId = "123456789012"
                    region = "us-east-2"
                    enhancedScanning = {
                        enabled = True
                        scanFrequency = "SCAN_ON_PUSH"
                    }
                    rules = [
                        {
                            name = "ghcr"
                            ecrRepositoryPrefix = "ghcr"
                            upstreamRegistryUrl = "ghcr.io"
                            credentialArn = "arn:aws:secretsmanager:us-east-2:123456789012:secret:ecr-pullthroughcache/ghcr-AbCdEf"
                        },
                        {
                            name = "docker-hub"
                            ecrRepositoryPrefix = "docker-hub"
                            upstreamRegistryUrl = "registry-1.docker.io"
                            credentialArn = "arn:aws:secretsmanager:us-east-2:123456789012:secret:ecr-pullthroughcache/docker-hub-AbCdEf"
                        }
                    ]
                }
            }
            assertResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RegistryScanningConfiguration"
                    metadata.name = "platform"
                    spec.forProvider = {
                        region = "us-east-2"
                        scanType = "ENHANCED"
                        rule = [
                            {
                                scanFrequency = "SCAN_ON_PUSH"
                                repositoryFilter = [
                                    {
                                        "filter" = "ghcr/*"
                                        filterType = "WILDCARD"
                                    },
                                    {
                                        "filter" = "docker-hub/*"
                                        filterType = "WILDCARD"
                                    }
                                ]
                            }
                        ]
                    }
                }
            ]
        }
    },

    # Observed rule state produces rewrite-friendly status output.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "observed-rules-status"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = {
                apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                kind = "ECRRegistryCache"
                metadata.name = "platform"
                metadata.namespace = "default"
                spec = {
                    accountId = "123456789012"
                    region = "us-east-2"
                    rules = [
                        {
                            name = "ghcr"
                            ecrRepositoryPrefix = "ghcr"
                            upstreamRegistryUrl = "ghcr.io"
                            credentialArn = "arn:aws:secretsmanager:us-east-2:123456789012:secret:ecr-pullthroughcache/ghcr-AbCdEf"
                        }
                    ]
                }
            }
            observedResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata.name = "platform-ghcr"
                    metadata.namespace = "default"
                    metadata.annotations = {"crossplane.io/composition-resource-name" = "rule-ghcr"}
                    status.conditions = _ready_conditions
                    status.atProvider = {
                        registryId = "123456789012"
                        ecrRepositoryPrefix = "ghcr"
                        upstreamRegistryUrl = "ghcr.io"
                    }
                }
            ]
            assertResources = [
                {
                    apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                    kind = "ECRRegistryCache"
                    metadata.name = "platform"
                    metadata.namespace = "default"
                    status.registry = {
                        id = "123456789012"
                        host = "123456789012.dkr.ecr.us-east-2.amazonaws.com"
                    }
                    status.rules = [
                        {
                            name = "ghcr"
                            ready = True
                            ecrRepositoryPrefix = "ghcr"
                            upstreamRegistryUrl = "ghcr.io"
                            pullPrefix = "123456789012.dkr.ecr.us-east-2.amazonaws.com/ghcr"
                            createdAt = ""
                        }
                    ]
                }
            ]
        }
    },

    # Observe-only import: rules attach by ecrRepositoryPrefix, scanning by account ID.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "import-observe-only-external-names"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = {
                apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                kind = "ECRRegistryCache"
                metadata.name = "existing"
                metadata.namespace = "default"
                spec = {
                    accountId = "123456789012"
                    region = "us-east-2"
                    managementPolicies = ["Observe"]
                    enhancedScanning = {
                        enabled = True
                    }
                    rules = [
                        {
                            name = "ghcr"
                            ecrRepositoryPrefix = "ghcr"
                            upstreamRegistryUrl = "ghcr.io"
                            credentialArn = "arn:aws:secretsmanager:us-east-2:123456789012:secret:ecr-pullthroughcache/ghcr-AbCdEf"
                        }
                    ]
                }
            }
            assertResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata.name = "existing-ghcr"
                    metadata.annotations = {"crossplane.io/external-name" = "ghcr"}
                    spec.managementPolicies = ["Observe"]
                    spec.forProvider.ecrRepositoryPrefix = "ghcr"
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RegistryScanningConfiguration"
                    metadata.name = "existing"
                    metadata.annotations = {"crossplane.io/external-name" = "123456789012"}
                    spec.managementPolicies = ["Observe"]
                }
            ]
        }
    },

    # Resources that already exist keep the external name they have, whatever the spec now says.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "existing-resources-keep-external-names"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = {
                apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                kind = "ECRRegistryCache"
                metadata.name = "platform"
                metadata.namespace = "default"
                spec = {
                    accountId = "123456789012"
                    region = "us-east-2"
                    enhancedScanning = {
                        enabled = True
                    }
                    rules = [
                        {
                            name = "ghcr"
                            ecrRepositoryPrefix = "ghcr-renamed"
                            upstreamRegistryUrl = "ghcr.io"
                        }
                    ]
                }
            }
            observedResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata.name = "platform-ghcr"
                    metadata.namespace = "default"
                    metadata.annotations = {
                        "crossplane.io/composition-resource-name" = "rule-ghcr"
                        "crossplane.io/external-name" = "ghcr"
                    }
                    status.conditions = _ready_conditions
                    status.atProvider = {
                        registryId = "123456789012"
                        ecrRepositoryPrefix = "ghcr"
                        upstreamRegistryUrl = "ghcr.io"
                    }
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RegistryScanningConfiguration"
                    metadata.name = "platform"
                    metadata.namespace = "default"
                    metadata.annotations = {
                        "crossplane.io/composition-resource-name" = "registry-scanning-configuration"
                        "crossplane.io/external-name" = "999999999999"
                    }
                    status.conditions = _ready_conditions
                    status.atProvider = {
                        registryId = "999999999999"
                        scanType = "ENHANCED"
                    }
                }
            ]
            assertResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata.name = "platform-ghcr"
                    metadata.annotations = {"crossplane.io/external-name" = "ghcr"}
                    spec.forProvider.ecrRepositoryPrefix = "ghcr-renamed"
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RegistryScanningConfiguration"
                    metadata.name = "platform"
                    metadata.annotations = {"crossplane.io/external-name" = "999999999999"}
                }
            ]
        }
    },

    # A forProvider prefix override is the prefix the rule is looked up by.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "external-name-follows-for-provider-prefix"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = {
                apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                kind = "ECRRegistryCache"
                metadata.name = "platform"
                metadata.namespace = "default"
                spec = {
                    accountId = "123456789012"
                    region = "us-east-2"
                    rules = [
                        {
                            name = "ghcr"
                            ecrRepositoryPrefix = "ghcr"
                            upstreamRegistryUrl = "ghcr.io"
                            forProvider = {
                                ecrRepositoryPrefix = "other"
                            }
                        }
                    ]
                }
            }
            assertResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata.name = "platform-ghcr"
                    metadata.annotations = {"crossplane.io/external-name" = "other"}
                    spec.forProvider.ecrRepositoryPrefix = "other"
                }
            ]
        }
    },

    # Scan filters that start with * are strings, not YAML aliases.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "scan-filter-wildcards"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = {
                apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                kind = "ECRRegistryCache"
                metadata.name = "platform"
                metadata.namespace = "default"
                spec = {
                    accountId = "123456789012"
                    region = "us-east-2"
                    enhancedScanning = {
                        enabled = True
                        repositoryFilters = [
                            {"filter" = "*"},
                            {"filter" = "*-prod"}
                        ]
                    }
                    rules = [
                        {
                            name = "ghcr"
                            ecrRepositoryPrefix = "ghcr"
                            upstreamRegistryUrl = "ghcr.io"
                        }
                    ]
                }
            }
            assertResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RegistryScanningConfiguration"
                    metadata.name = "platform"
                    spec.forProvider.rule = [
                        {
                            scanFrequency = "CONTINUOUS_SCAN"
                            repositoryFilter = [
                                {
                                    "filter" = "*"
                                    filterType = "WILDCARD"
                                },
                                {
                                    "filter" = "*-prod"
                                    filterType = "WILDCARD"
                                }
                            ]
                        }
                    ]
                }
            ]
        }
    },

    # Prefixes that look like numbers or booleans stay strings.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "numeric-looking-prefixes-stay-strings"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = {
                apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                kind = "ECRRegistryCache"
                metadata.name = "platform"
                metadata.namespace = "default"
                spec = {
                    accountId = "123456789012"
                    region = "us-east-2"
                    rules = [
                        {
                            name = "y2024"
                            ecrRepositoryPrefix = "2024"
                            upstreamRegistryUrl = "ghcr.io"
                            repositoryCreationTemplate = {
                                enabled = True
                            }
                        },
                        {
                            name = "v15"
                            ecrRepositoryPrefix = "1.5"
                            upstreamRegistryUrl = "quay.io"
                        },
                        {
                            name = "bool"
                            ecrRepositoryPrefix = "true"
                            upstreamRegistryUrl = "registry.k8s.io"
                            upstreamRepositoryPrefix = "2025"
                        }
                    ]
                }
            }
            assertResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata.name = "platform-y2024"
                    metadata.annotations = {"crossplane.io/external-name" = "2024"}
                    spec.forProvider.ecrRepositoryPrefix = "2024"
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RepositoryCreationTemplate"
                    metadata.name = "platform-y2024"
                    spec.forProvider.prefix = "2024"
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata.name = "platform-v15"
                    metadata.annotations = {"crossplane.io/external-name" = "1.5"}
                    spec.forProvider.ecrRepositoryPrefix = "1.5"
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata.name = "platform-bool"
                    metadata.annotations = {"crossplane.io/external-name" = "true"}
                    spec.forProvider.ecrRepositoryPrefix = "true"
                    spec.forProvider.upstreamRepositoryPrefix = "2025"
                }
            ]
        }
    },

    # enhancedScanning.rules renders one scanning rule per entry instead of the single-rule form.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "enhanced-scanning-multiple-rules"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = {
                apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                kind = "ECRRegistryCache"
                metadata.name = "platform"
                metadata.namespace = "default"
                spec = {
                    accountId = "123456789012"
                    region = "us-east-2"
                    enhancedScanning = {
                        enabled = True
                        rules = [
                            {
                                scanFrequency = "CONTINUOUS_SCAN"
                                repositoryFilters = [
                                    {"filter" = "prod/*"}
                                ]
                            },
                            {
                                scanFrequency = "SCAN_ON_PUSH"
                                repositoryFilters = [
                                    {"filter" = "*"}
                                ]
                            }
                        ]
                    }
                    rules = [
                        {
                            name = "ghcr"
                            ecrRepositoryPrefix = "ghcr"
                            upstreamRegistryUrl = "ghcr.io"
                        }
                    ]
                }
            }
            assertResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RegistryScanningConfiguration"
                    metadata.name = "platform"
                    spec.forProvider = {
                        region = "us-east-2"
                        scanType = "ENHANCED"
                        rule = [
                            {
                                scanFrequency = "CONTINUOUS_SCAN"
                                repositoryFilter = [
                                    {
                                        "filter" = "prod/*"
                                        filterType = "WILDCARD"
                                    }
                                ]
                            },
                            {
                                scanFrequency = "SCAN_ON_PUSH"
                                repositoryFilter = [
                                    {
                                        "filter" = "*"
                                        filterType = "WILDCARD"
                                    }
                                ]
                            }
                        ]
                    }
                }
            ]
        }
    },

    # appliedFor overrides the PULL_THROUGH_CACHE default.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "repository-creation-template-applied-for"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = {
                apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                kind = "ECRRegistryCache"
                metadata.name = "platform"
                metadata.namespace = "default"
                spec = {
                    accountId = "123456789012"
                    region = "us-east-2"
                    rules = [
                        {
                            name = "ghcr"
                            ecrRepositoryPrefix = "ghcr"
                            upstreamRegistryUrl = "ghcr.io"
                            repositoryCreationTemplate = {
                                enabled = True
                                appliedFor = ["PULL_THROUGH_CACHE", "REPLICATION"]
                            }
                        }
                    ]
                }
            }
            assertResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RepositoryCreationTemplate"
                    metadata.name = "platform-ghcr"
                    spec.forProvider.prefix = "ghcr"
                    spec.forProvider.appliedFor = ["PULL_THROUGH_CACHE", "REPLICATION"]
                }
            ]
        }
    },

    # A prefix without a pull-through cache rule has its template in
    # repositoryCreationTemplates; it renders next to the template of a rule,
    # also under the same entry name.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "repository-creation-templates-without-a-rule"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = _xr_with_templates
            assertResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RepositoryCreationTemplate"
                    metadata.name = "platform-ghcr"
                    metadata.annotations = {"crossplane.io/composition-resource-name" = "template-ghcr"}
                    spec.forProvider.prefix = "ghcr"
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RepositoryCreationTemplate"
                    metadata.name = "platform-template-root"
                    metadata.annotations = {"crossplane.io/composition-resource-name" = "repository-creation-template-root"}
                    spec.forProvider = {
                        region = "us-east-2"
                        prefix = "ROOT"
                        appliedFor = ["REPLICATION"]
                        resourceTags = {}
                        "(length(keys(@)))" = 4
                    }
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RepositoryCreationTemplate"
                    metadata.name = "platform-template-ghcr"
                    metadata.annotations = {"crossplane.io/composition-resource-name" = "repository-creation-template-ghcr"}
                    spec.forProvider = {
                        prefix = "ghcr-mirror"
                        appliedFor = ["CREATE_ON_PUSH"]
                        description = "Pushed: by CI"
                        customRoleArn = "arn:aws:iam::123456789012:role/ecr-template"
                        imageTagMutability = "IMMUTABLE_WITH_EXCLUSION"
                        imageTagMutabilityExclusionFilter = [{"filter" = "latest*", filterType = "WILDCARD"}]
                        encryptionConfiguration = [{encryptionType = "AES256"}]
                        lifecyclePolicy = "{}"
                        repositoryPolicy = "{}"
                        resourceTags = {team = "platform"}
                    }
                }
            ]
        }
    },

    # The XR is not ready while a template without a rule is not.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "ready-waits-for-templates-without-a-rule"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = _xr_with_templates
            observedResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata = {
                        name = "platform-ghcr"
                        namespace = "default"
                        annotations = {"crossplane.io/composition-resource-name" = "rule-ghcr"}
                    }
                    status.conditions = _ready_conditions
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RepositoryCreationTemplate"
                    metadata = {
                        name = "platform-ghcr"
                        namespace = "default"
                        annotations = {"crossplane.io/composition-resource-name" = "template-ghcr"}
                    }
                    status.conditions = _ready_conditions
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RepositoryCreationTemplate"
                    metadata = {
                        name = "platform-template-root"
                        namespace = "default"
                        annotations = {"crossplane.io/composition-resource-name" = "repository-creation-template-root"}
                    }
                    status.conditions = _ready_conditions
                }
            ]
            assertResources = [
                {
                    apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                    kind = "ECRRegistryCache"
                    metadata.name = "platform"
                    status.ready = False
                }
            ]
        }
    },

    # With every template ready, the XR is.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "ready-with-templates-without-a-rule"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = _xr_with_templates
            observedResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "PullThroughCacheRule"
                    metadata = {
                        name = "platform-ghcr"
                        namespace = "default"
                        annotations = {"crossplane.io/composition-resource-name" = "rule-ghcr"}
                    }
                    status.conditions = _ready_conditions
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RepositoryCreationTemplate"
                    metadata = {
                        name = "platform-ghcr"
                        namespace = "default"
                        annotations = {"crossplane.io/composition-resource-name" = "template-ghcr"}
                    }
                    status.conditions = _ready_conditions
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RepositoryCreationTemplate"
                    metadata = {
                        name = "platform-template-root"
                        namespace = "default"
                        annotations = {"crossplane.io/composition-resource-name" = "repository-creation-template-root"}
                    }
                    status.conditions = _ready_conditions
                },
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RepositoryCreationTemplate"
                    metadata = {
                        name = "platform-template-ghcr"
                        namespace = "default"
                        annotations = {"crossplane.io/composition-resource-name" = "repository-creation-template-ghcr"}
                    }
                    status.conditions = _ready_conditions
                }
            ]
            assertResources = [
                {
                    apiVersion = "aws.hops.ops.com.ai/v1alpha1"
                    kind = "ECRRegistryCache"
                    metadata.name = "platform"
                    status.ready = True
                }
            ]
        }
    },

    # defaultRule: false makes no scanning rule at all.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "enhanced-scanning-without-rules"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = _xr_with_scanning({enabled = True, defaultRule = False})
            assertResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RegistryScanningConfiguration"
                    metadata.name = "platform"
                    spec.forProvider = {
                        region = "us-east-2"
                        scanType = "ENHANCED"
                        "(contains(keys(@), 'rule'))" = False
                    }
                }
            ]
        }
    },

    # Empty rules alone still means the rule made from the cache prefixes.
    {
        apiVersion = "meta.dev.upbound.io/v1alpha1"
        kind = "CompositionTest"
        metadata.name = "enhanced-scanning-empty-rules-keep-the-default-rule"
        spec = {
            compositionPath = "apis/ecrregistrycaches/composition.yaml"
            xrdPath = "apis/ecrregistrycaches/definition.yaml"
            timeoutSeconds = 60
            validate = False
            xr = _xr_with_scanning({enabled = True, rules = []})
            assertResources = [
                {
                    apiVersion = "ecr.aws.m.upbound.io/v1beta1"
                    kind = "RegistryScanningConfiguration"
                    metadata.name = "platform"
                    spec.forProvider.rule = [{scanFrequency = "CONTINUOUS_SCAN", repositoryFilter = [{"filter" = "ghcr/*", filterType = "WILDCARD"}]}]
                }
            ]
        }
    }
]
items = _items
