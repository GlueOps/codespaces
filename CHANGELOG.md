# Changelog

## [0.175.0](https://github.com/GlueOps/codespaces/compare/v0.174.0...v0.175.0) (2026-12-25)


### Features

* add glueops-ai to install the GlueOps AI plugins ([#748](https://github.com/GlueOps/codespaces/issues/748)) ([497980c](https://github.com/GlueOps/codespaces/commit/497980c52cf7294be3f60922411bc9b1ab43f4e5))

## [0.174.0](https://github.com/GlueOps/codespaces/compare/v0.173.0...v0.174.0) (2026-12-25)


### Features

* tune the VM for k3d like GlueKube and add k3d-etcd-defrag ([#739](https://github.com/GlueOps/codespaces/issues/739)) ([1663cd2](https://github.com/GlueOps/codespaces/commit/1663cd25c457c6a61c7d188d845d1c3054ab06d2))

## [0.173.0](https://github.com/GlueOps/codespaces/compare/v0.172.0...v0.173.0) (2026-12-23)


### Features

* publish a slim image for captain upgrades ([#733](https://github.com/GlueOps/codespaces/issues/733)) ([d5f1aae](https://github.com/GlueOps/codespaces/commit/d5f1aaebdbcea8ca2996365f4509c8475a9561b8))

## [0.172.0](https://github.com/GlueOps/codespaces/compare/v0.171.1...v0.172.0) (2026-12-22)


### Features

* add gluekube-k9s, a tmux session with the gluekube-ssh forward and k9s ([#726](https://github.com/GlueOps/codespaces/issues/726)) ([7536876](https://github.com/GlueOps/codespaces/commit/7536876f3045260b0ba8ef70f7ea9b7b78d88394))

## [0.171.1](https://github.com/GlueOps/codespaces/compare/v0.171.0...v0.171.1) (2026-12-19)


### Dependencies

* update dependency opentofu/opentofu to v1.12.14 ([#666](https://github.com/GlueOps/codespaces/issues/666)) ([ed5ee5a](https://github.com/GlueOps/codespaces/commit/ed5ee5ac9e36a1a55d58aa6438d67e0f4b89b4c0))

## [0.171.0](https://github.com/GlueOps/codespaces/compare/v0.170.1...v0.171.0) (2026-12-09)


### ⚠ BREAKING CHANGES

* replace the bash gluekube_ssh with the gluekube-ssh Go binary ([#671](https://github.com/GlueOps/codespaces/issues/671))

### Features

* replace the bash gluekube_ssh with the gluekube-ssh Go binary ([#671](https://github.com/GlueOps/codespaces/issues/671)) ([e8cd054](https://github.com/GlueOps/codespaces/commit/e8cd054a2415d58eac6c9ab7d80e832dd4fe165b))

## [0.170.1](https://github.com/GlueOps/codespaces/compare/v0.170.0...v0.170.1) (2026-12-08)


### Bug Fixes

* hold pipx below 1.19.3 so the image builds ([#669](https://github.com/GlueOps/codespaces/issues/669)) ([df2cd46](https://github.com/GlueOps/codespaces/commit/df2cd46af6364f051fa9d00f6f4c8c40dd9e7f02))


### Miscellaneous Chores

* **main:** release 0.170.0 ([#668](https://github.com/GlueOps/codespaces/issues/668)) ([6259abe](https://github.com/GlueOps/codespaces/commit/6259abead4c47343619ba471daaceb7840bff11e))

## [0.170.0](https://github.com/GlueOps/codespaces/compare/v0.169.0...v0.170.0) (2026-12-08)


### Features

* add the OpenBao CLI to the codespace and the VM ([#667](https://github.com/GlueOps/codespaces/issues/667)) ([c5a4d0d](https://github.com/GlueOps/codespaces/commit/c5a4d0deb4254999ffd6871edcd0a1bc38857577))


### Miscellaneous Chores

* sync release-please manifest with v0.169.0 ([#664](https://github.com/GlueOps/codespaces/issues/664)) ([47e69e6](https://github.com/GlueOps/codespaces/commit/47e69e64f973d001552ce059fdc2245e6b8235a4))

## [0.169.0](https://github.com/GlueOps/codespaces/compare/v0.168.0...v0.169.0) (2026-12-04)


### ⚠ BREAKING CHANGES

* replace the bash captain_utils with the captain-utils Go binary ([#657](https://github.com/GlueOps/codespaces/issues/657))

### Features

* add sofka ([#661](https://github.com/GlueOps/codespaces/issues/661)) ([7692d0c](https://github.com/GlueOps/codespaces/commit/7692d0c9f79035358e422fb6a5e0a73e0f7b2af7))
* replace the bash captain_utils with the captain-utils Go binary ([#657](https://github.com/GlueOps/codespaces/issues/657)) ([4d4b4ee](https://github.com/GlueOps/codespaces/commit/4d4b4ee3ddae5f7f06e69f93bc65fb4a5c179de8))

## [0.168.0](https://github.com/GlueOps/codespaces/compare/v0.167.0...v0.168.0) (2026-12-01)


### ⚠ BREAKING CHANGES

* push VM metrics with GlueOps/host-metrics ([#655](https://github.com/GlueOps/codespaces/issues/655))

### Features

* push VM metrics with GlueOps/host-metrics ([#655](https://github.com/GlueOps/codespaces/issues/655)) ([748e5a1](https://github.com/GlueOps/codespaces/commit/748e5a13878127c281cb036a575539331a75ae15))

## [0.167.0](https://github.com/GlueOps/codespaces/compare/v0.166.0...v0.167.0) (2026-12-01)


### Features

* **deps:** update dependency microsoft/vscode to v1.145.3 ([#636](https://github.com/GlueOps/codespaces/issues/636)) ([dacf75d](https://github.com/GlueOps/codespaces/commit/dacf75d5ff723a1c194be4ba3b2b4a823a9b20b0))
* fetch opentofu providers and modules through the tofu mirror ([#629](https://github.com/GlueOps/codespaces/issues/629)) ([29eb439](https://github.com/GlueOps/codespaces/commit/29eb4390c78d25aebf0f72a76c85341b0a8887c9))
* send the VM's node_exporter metrics to an OTLP endpoint ([#654](https://github.com/GlueOps/codespaces/issues/654)) ([ae2e5bd](https://github.com/GlueOps/codespaces/commit/ae2e5bd85dd2472c37c3d71787323669f22b56d1))


### Dependencies

* update dependency cloudflare/cloudflared to v2026.10.1 ([#637](https://github.com/GlueOps/codespaces/issues/637)) ([78100b6](https://github.com/GlueOps/codespaces/commit/78100b60d2bc2640fe7bf941db9689838168df1c))
* update dependency cloudflare/cloudflared to v2026.10.7 ([#647](https://github.com/GlueOps/codespaces/issues/647)) ([b0f69fc](https://github.com/GlueOps/codespaces/commit/b0f69fce0e1c00aba87f4cafedaaaa1294d2c9d0))
* update dependency hashicorp/packer to v1.16.2 ([#641](https://github.com/GlueOps/codespaces/issues/641)) ([6be6cb8](https://github.com/GlueOps/codespaces/commit/6be6cb8129af02dddd90c9a334e7b1adf2560620))
* update dependency packer to v1.16.2 ([#643](https://github.com/GlueOps/codespaces/issues/643)) ([914070c](https://github.com/GlueOps/codespaces/commit/914070c259cade3ec3467f8e916be203a75bbc13))

## [0.166.0](https://github.com/GlueOps/codespaces/compare/v0.165.0...v0.166.0) (2026-11-16)


### Features

* app-chart-preflight, a check to run before an app chart bump (captain_utils menu item) ([#630](https://github.com/GlueOps/codespaces/issues/630)) ([5b1cd35](https://github.com/GlueOps/codespaces/commit/5b1cd35aa724671227dad882c1bae4042466b246))
* **deps:** update actions/create-github-app-token action to v3.3.0 ([#635](https://github.com/GlueOps/codespaces/issues/635)) ([117dd6d](https://github.com/GlueOps/codespaces/commit/117dd6d40a40b2843213b522e52ac0effdad07d4))
* **deps:** update dependency cloudflare/cloudflared to v2026.10.0 ([#625](https://github.com/GlueOps/codespaces/issues/625)) ([652b776](https://github.com/GlueOps/codespaces/commit/652b776cd840a54b0f61130f575e1b0ba42c4a0e))

## [0.165.0](https://github.com/GlueOps/codespaces/compare/v0.164.0...v0.165.0) (2026-11-10)


### ⚠ BREAKING CHANGES

* browser shells on the codespace VM ([#628](https://github.com/GlueOps/codespaces/issues/628))

### Features

* browser shells on the codespace VM ([#628](https://github.com/GlueOps/codespaces/issues/628)) ([4c00e8c](https://github.com/GlueOps/codespaces/commit/4c00e8c444cd7e8bc755ba06c8862131ee70b96f))


### Dependencies

* update docker/login-action digest to 8aa5831 ([#626](https://github.com/GlueOps/codespaces/issues/626)) ([7203e9f](https://github.com/GlueOps/codespaces/commit/7203e9f7f47f89843c05ba69a7d843a19ea40845))

## [0.164.0](https://github.com/GlueOps/codespaces/compare/v0.163.0...v0.164.0) (2026-11-03)


### ⚠ BREAKING CHANGES

* self-healing codespace VM ([#621](https://github.com/GlueOps/codespaces/issues/621))

### Features

* self-healing codespace VM ([#621](https://github.com/GlueOps/codespaces/issues/621)) ([f97537e](https://github.com/GlueOps/codespaces/commit/f97537e6739301637f377a57ae66fe701eca790d))


### Bug Fixes

* keep libvirt and Proxmox codespaces from re-initialising on every restart ([#622](https://github.com/GlueOps/codespaces/issues/622)) ([ed2f321](https://github.com/GlueOps/codespaces/commit/ed2f3211cd8174af6e50e55f048196d05e0d48cb))

## [0.163.0](https://github.com/GlueOps/codespaces/compare/v0.162.0...v0.163.0) (2026-11-02)


### Features

* **deps:** update dependency hashicorp/packer to v1.16.1 ([#565](https://github.com/GlueOps/codespaces/issues/565)) ([76a73ce](https://github.com/GlueOps/codespaces/commit/76a73ce82ce4a1fa8d1368abe1f34c226c78b193))
* **deps:** update versions (Opentofu 1.11.14 - &gt; 1.12.11, argocd 3.4.9 ([d8dbc82](https://github.com/GlueOps/codespaces/commit/d8dbc82557039e521c151e002d022f00d27bdee1))
* **deps:** update versions (Opentofu 1.11.14 - &gt; 1.12.11, argocd 3.4.9 -&gt; 3.4.12, claudecode 2.1.288 -&gt; 2.1.316) ([#620](https://github.com/GlueOps/codespaces/issues/620)) ([d8dbc82](https://github.com/GlueOps/codespaces/commit/d8dbc82557039e521c151e002d022f00d27bdee1))
* update cloudflare/cloudflared to 2026.9.1 #minor ([#611](https://github.com/GlueOps/codespaces/issues/611)) ([09bad84](https://github.com/GlueOps/codespaces/commit/09bad841f794f91787143988d5931f6eabbd88b6))
* update kindest/node to v1.35.8 #minor ([#576](https://github.com/GlueOps/codespaces/issues/576)) ([48aaf12](https://github.com/GlueOps/codespaces/commit/48aaf1277240b91c424c0b8ba15cb653cb721f08))
* update kubernetes-sigs/kind to v0.33.0 #minor ([#608](https://github.com/GlueOps/codespaces/issues/608)) ([da7d6f7](https://github.com/GlueOps/codespaces/commit/da7d6f79dd286a4f8b19344cf7a1f73d40ee0dbb))


### Bug Fixes

* **devcontainer:** bump node to 22.23.4 for CVE-2026-111497 ([#617](https://github.com/GlueOps/codespaces/issues/617)) ([6263d96](https://github.com/GlueOps/codespaces/commit/6263d9617027ae21368eb687909072f15c95ced1))


### Miscellaneous Chores

* **fallback:** update docker/login-action ([#615](https://github.com/GlueOps/codespaces/issues/615)) ([a650d8e](https://github.com/GlueOps/codespaces/commit/a650d8ef81ec9d5c9d7830a0ede08ddd9134aaae))
* **patch:** update packer to v1.16.1 #patch ([#614](https://github.com/GlueOps/codespaces/issues/614)) ([2eae3a5](https://github.com/GlueOps/codespaces/commit/2eae3a5e71764e8cd8c853b65569927d37250ed5))
* **patch:** update rlespinasse/github-slug-action to v5.7.1 #patch ([#609](https://github.com/GlueOps/codespaces/issues/609)) ([e41e2d6](https://github.com/GlueOps/codespaces/commit/e41e2d6b219cad2b750063f52c554f2f68cf1c72))


### Dependencies

* update dependency @anthropic-ai/claude-code to v2.1.288 ([#603](https://github.com/GlueOps/codespaces/issues/603)) ([a273c2b](https://github.com/GlueOps/codespaces/commit/a273c2bc79d016c45840aed5acfc8e1867f2101e))
* update dependency cloudflare/cloudflared to v2026.9.3 ([#616](https://github.com/GlueOps/codespaces/issues/616)) ([7468af4](https://github.com/GlueOps/codespaces/commit/7468af49277447be2e0093e1fbcf2bc0b40fd07e))
* update dependency databus23/helm-diff to v3.15.15 ([#618](https://github.com/GlueOps/codespaces/issues/618)) ([05ccdfe](https://github.com/GlueOps/codespaces/commit/05ccdfe85b1198fb8cccd6f2d473d3779f56fc90))

## [0.162.0](https://github.com/GlueOps/codespaces/compare/v0.161.1...v0.162.0) (2026-09-18)


### Features

* update argoproj/argo-cd to v3.4.7 #minor ([#489](https://github.com/GlueOps/codespaces/issues/489)) ([46ae826](https://github.com/GlueOps/codespaces/commit/46ae82666b8e69d5df8064fb21b9f67ed3f70bee))
* update cloudflare/cloudflared to 2026.8.2 #minor ([#590](https://github.com/GlueOps/codespaces/issues/590)) ([92835e4](https://github.com/GlueOps/codespaces/commit/92835e4198edcb3d7b4ec0c8c679c0870adda75d))
* update helm/helm to v3.21.4 #minor ([#494](https://github.com/GlueOps/codespaces/issues/494)) ([67689b4](https://github.com/GlueOps/codespaces/commit/67689b4de826dcf7f738e9a69ac0f1cfa2ce0807))
* update packer to v1.12.0 #minor ([#596](https://github.com/GlueOps/codespaces/issues/596)) ([2129161](https://github.com/GlueOps/codespaces/commit/2129161273a2d14bde665584ee48f8e24b67ea3d))
* update packer to v1.13.1 #minor ([#597](https://github.com/GlueOps/codespaces/issues/597)) ([90e2ebe](https://github.com/GlueOps/codespaces/commit/90e2ebe6102185aff21b30daf868f7a89d379217))
* update packer to v1.14.3 #minor ([#598](https://github.com/GlueOps/codespaces/issues/598)) ([3ac4e0d](https://github.com/GlueOps/codespaces/commit/3ac4e0d5965b84ea97e8708dfded8e70567eb4e4))
* update packer to v1.15.4 #minor ([#599](https://github.com/GlueOps/codespaces/issues/599)) ([ef6344d](https://github.com/GlueOps/codespaces/commit/ef6344d5297da8220c8d6c0ce8d6b0d48f431863))
* update packer to v1.16.0 #minor ([#600](https://github.com/GlueOps/codespaces/issues/600)) ([d8b7316](https://github.com/GlueOps/codespaces/commit/d8b7316d98421cfcdb5b9554dd0266a5fa50b158))


### Miscellaneous Chores

* **patch:** update @anthropic-ai/claude-code to 2.1.234 #patch ([#588](https://github.com/GlueOps/codespaces/issues/588)) ([a76244d](https://github.com/GlueOps/codespaces/commit/a76244dcacb31718c500b88851d6b0bac536ff22))
* **patch:** update databus23/helm-diff to v3.15.11 #patch ([#587](https://github.com/GlueOps/codespaces/issues/587)) ([682713e](https://github.com/GlueOps/codespaces/commit/682713e3e233da7c84cea749a096b341afced4bb))
* **patch:** update tools to their latest patch releases #patch ([#602](https://github.com/GlueOps/codespaces/issues/602)) ([eb8d11d](https://github.com/GlueOps/codespaces/commit/eb8d11d6bef578bff1555085abb34f1dc3fb0b50))

## [0.161.1](https://github.com/GlueOps/codespaces/compare/v0.161.0...v0.161.1) (2026-08-31)


### Bug Fixes

* **gluekube-ssh:** one shared bastion connection per run, and a banner people can actually use ([#584](https://github.com/GlueOps/codespaces/issues/584)) ([b65b276](https://github.com/GlueOps/codespaces/commit/b65b276b62a819b0e5480d2f6aae0be174d27598))
* **gluekube-ssh:** reach nodes through the bastion without agent forwarding ([#586](https://github.com/GlueOps/codespaces/issues/586)) ([925b28f](https://github.com/GlueOps/codespaces/commit/925b28fe9b6181734987730d273fe94e736bb105))

## [0.161.0](https://github.com/GlueOps/codespaces/compare/v0.160.0...v0.161.0) (2026-08-31)


### Features

* **gluekube-ssh:** containerized ansible shell across cluster nodes ([#582](https://github.com/GlueOps/codespaces/issues/582)) ([8db4218](https://github.com/GlueOps/codespaces/commit/8db4218237265f559e5e8523441265fdaca65aef))

## [0.160.0](https://github.com/GlueOps/codespaces/compare/v0.159.1...v0.160.0) (2026-08-28)


### Features

* **crds:** offer a re-apply when nothing differs, instead of doing one ([#578](https://github.com/GlueOps/codespaces/issues/578)) ([67728cb](https://github.com/GlueOps/codespaces/commit/67728cba93f94bf06e13696e8246c5db308468ff))

## [0.159.1](https://github.com/GlueOps/codespaces/compare/v0.159.0...v0.159.1) (2026-08-28)


### Code Refactoring

* **crds:** replace the text guards with structure and behavioural tests ([#574](https://github.com/GlueOps/codespaces/issues/574)) ([0c6ad8f](https://github.com/GlueOps/codespaces/commit/0c6ad8f4741b4b69976be4dfd7243b114474c579))

## [0.159.0](https://github.com/GlueOps/codespaces/compare/v0.158.0...v0.159.0) (2026-08-28)


### ⚠ BREAKING CHANGES

* metadata the bundle does not ship is now removed key-by-key rather than by whole-object replace. The observable result is the same minus the collateral.

### Bug Fixes

* stop using kubectl replace on CRDs — it strips finalizers and destroys terminating CRDs ([#572](https://github.com/GlueOps/codespaces/issues/572)) ([c26ad8f](https://github.com/GlueOps/codespaces/commit/c26ad8f96ddf9574909e8d0331a45485b8f1634c))

## [0.158.0](https://github.com/GlueOps/codespaces/compare/v0.157.0...v0.158.0) (2026-08-27)


### Features

* converge CRDs on the bundle with apply followed by replace ([#569](https://github.com/GlueOps/codespaces/issues/569)) ([8ecfbe1](https://github.com/GlueOps/codespaces/commit/8ecfbe1f88e106c75dd5b6b50fc427a3d3bdb2e0))

## [0.157.0](https://github.com/GlueOps/codespaces/compare/v0.156.0...v0.157.0) (2026-08-27)


### ⚠ BREAKING CHANGES

* needs platform-crds >= 0.1.0 for profiles. Older bundles still work (no subcharts, no schema: every CRD renders), so the two can be released in any order.

### Features

* select CRD profiles from the cluster's platform.yaml ([#567](https://github.com/GlueOps/codespaces/issues/567)) ([6ea4323](https://github.com/GlueOps/codespaces/commit/6ea4323c024e075cbd348cb46d8144a266f7f12f))

## [0.156.0](https://github.com/GlueOps/codespaces/compare/v0.155.1...v0.156.0) (2026-08-27)


### Features

* bake build metadata into the image as env vars #minor ([#533](https://github.com/GlueOps/codespaces/issues/533)) ([994ec3b](https://github.com/GlueOps/codespaces/commit/994ec3b478e7cb5918ae3d315be045a7cc5d4b2d))
* **captain_utils:** add crds menu item for the platform-crds bundle ([#566](https://github.com/GlueOps/codespaces/issues/566)) ([9f484ff](https://github.com/GlueOps/codespaces/commit/9f484ff5ae9e1b0ed454248a5f9fa2904d390dae))
* create rotate-aws-eks-iam-keys.sh ([#556](https://github.com/GlueOps/codespaces/issues/556)) ([3e4228c](https://github.com/GlueOps/codespaces/commit/3e4228ce1854066108ebaaa4f247f04a557ece23))
* update cloudflare/cloudflared to 2026.7.1 #minor ([#555](https://github.com/GlueOps/codespaces/issues/555)) ([57dd421](https://github.com/GlueOps/codespaces/commit/57dd42107fd8e3d386ce757d4a4f779d7f1c0b59))
* update rlespinasse/github-slug-action to v5.7.0 #minor ([#559](https://github.com/GlueOps/codespaces/issues/559)) ([6ff6e3c](https://github.com/GlueOps/codespaces/commit/6ff6e3c0b2bb3ce0f0e8dbc0ad8700579df3bf28))


### Miscellaneous Chores

* **patch:** update @anthropic-ai/claude-code to 2.1.220 #patch ([#553](https://github.com/GlueOps/codespaces/issues/553)) ([411c4bc](https://github.com/GlueOps/codespaces/commit/411c4bc1a577ee739c160f8c5ebecaa646fea044))
* **patch:** update cloudflare/cloudflared to 2026.7.3 #patch ([#560](https://github.com/GlueOps/codespaces/issues/560)) ([2558a85](https://github.com/GlueOps/codespaces/commit/2558a8543b823c18f72023d4af861b3b452c219a))
* **patch:** update opentofu/opentofu to v1.11.13 #patch ([#558](https://github.com/GlueOps/codespaces/issues/558)) ([7050a76](https://github.com/GlueOps/codespaces/commit/7050a76fc5c3d04a577304568889f9cac131500c))

## [0.155.1](https://github.com/GlueOps/codespaces/compare/v0.155.0...v0.155.1) (2026-08-02)


### Bug Fixes

* pin sish tunnel auth to the dedicated key with IdentitiesOnly ([#551](https://github.com/GlueOps/codespaces/issues/551)) ([68091f8](https://github.com/GlueOps/codespaces/commit/68091f87a4797f2d4e3bba4276d87d66e75ea2c8))

## [0.155.0](https://github.com/GlueOps/codespaces/compare/v0.154.1...v0.155.0) (2026-08-02)


### Features

* read tunnel endpoint from /etc/glueops/tunnel_endpoint ([#550](https://github.com/GlueOps/codespaces/issues/550)) ([97e7548](https://github.com/GlueOps/codespaces/commit/97e754857d62cb0964ecf1a3e9fc56ba71b41b98))


### Miscellaneous Chores

* add Apache-2.0 LICENSE ([#547](https://github.com/GlueOps/codespaces/issues/547)) ([e9757d9](https://github.com/GlueOps/codespaces/commit/e9757d9221ece1aa9631a0906e272d5fd9ce473a))
* **fallback:** update docker/login-action ([#542](https://github.com/GlueOps/codespaces/issues/542)) ([29d72ee](https://github.com/GlueOps/codespaces/commit/29d72eeeefe5c66d0595c85a55ab97d359430538))
* **patch:** update @anthropic-ai/claude-code to 2.1.200 #patch ([#549](https://github.com/GlueOps/codespaces/issues/549)) ([0b85449](https://github.com/GlueOps/codespaces/commit/0b854498365861e5b147f2252fcab523c39955b7))

## [0.154.1](https://github.com/GlueOps/codespaces/compare/v0.154.0...v0.154.1) (2026-07-29)


### Bug Fixes

* enable cloud-init on Incus VMs ([df9c02a](https://github.com/GlueOps/codespaces/commit/df9c02a4207944273661a7f129d972ced4623567))

## [0.154.0](https://github.com/GlueOps/codespaces/compare/v0.153.0...v0.154.0) (2026-07-29)


### Features

* upgrade Packer VM base to Debian 13 and install incus-agent ([8292554](https://github.com/GlueOps/codespaces/commit/8292554f574aee6fe31036d82693b74546f4dd99))


### Bug Fixes

* write inotify sysctl to /etc/sysctl.d for Debian 13 ([da61828](https://github.com/GlueOps/codespaces/commit/da6182883c9da1bb7077d0c1d7ae6ebb2681fc97))


### Miscellaneous Chores

* fail the build on any apt source error (apt --error-on=any) ([e55f27a](https://github.com/GlueOps/codespaces/commit/e55f27a3a67a4a1f4873f365fdcf3ef3542f3928))

## [0.153.0](https://github.com/GlueOps/codespaces/compare/v0.152.0...v0.153.0) (2026-07-27)


### Features

* open a terminal at startup instead of the welcome tab ([ed8f3e1](https://github.com/GlueOps/codespaces/commit/ed8f3e1371037d674ead52815b1f8a7ceda2209d))


### Miscellaneous Chores

* disable VS Code welcome tab on codespace launch ([9e380f3](https://github.com/GlueOps/codespaces/commit/9e380f38dec1d237a7b7ffccadcd6171c897cb48))

## [0.152.0](https://github.com/GlueOps/codespaces/compare/v0.151.0...v0.152.0) (2026-07-27)


### Features

* add quick-connect (fresh kubeconfig + master port-forward) to gluekube_ssh ([5ecd720](https://github.com/GlueOps/codespaces/commit/5ecd7201593c96bb1556110b554643811f630a09))


### Bug Fixes

* address review findings on gluekube_ssh quick-connect ([3aa1850](https://github.com/GlueOps/codespaces/commit/3aa1850c130ea6bdbeb49da941cb353acc505954))
* random bastion port for kubectl_mode forward; drop dead port_forward helpers ([9e2f5d8](https://github.com/GlueOps/codespaces/commit/9e2f5d8085cd11eaa294bda4df0fe8dafed7174c))
* robust port-6443 handling in gluekube_ssh quick-connect ([b7e68d2](https://github.com/GlueOps/codespaces/commit/b7e68d2bebc9a5883a1a1373db30cb3832ac3c0d))
* use a random bastion-side port for the quick-connect tunnel ([b7467b3](https://github.com/GlueOps/codespaces/commit/b7467b3a5608742b5d7c6fc3333d74fb337e5563))


### Code Refactoring

* derive org from cluster FQDN to speed up headless resolution ([93856ff](https://github.com/GlueOps/codespaces/commit/93856ff712775ee84355f0ca71028022409d4f02))

## [0.151.0](https://github.com/GlueOps/codespaces/compare/v0.150.0...v0.151.0) (2026-07-27)


### Features

* bake the shimmed serve-web server into the image at build ([6461e76](https://github.com/GlueOps/codespaces/commit/6461e76fd69f9891a514030998f71a513a144c5c))
* disable VS Code Workspace Trust for code serve-web ([1218b74](https://github.com/GlueOps/codespaces/commit/1218b749a606083457dfa0a534d914054bc0cbc7))
* front-load the server download so first connect is prompt-free (single dev) ([3aab47c](https://github.com/GlueOps/codespaces/commit/3aab47c43b3ea94b14035060359edd40c79c46a5))


### Bug Fixes

* address final review nits on the trust shim ([ca3c4e1](https://github.com/GlueOps/codespaces/commit/ca3c4e13b860ffd5de4a15b5eae72b43a0e1f36a))
* trigger serve-web server download before patching ([6962bd7](https://github.com/GlueOps/codespaces/commit/6962bd7fb438b6807e370c1d2751db2e1dc55fff))


### Documentation

* add inline "IF THIS BREAKS" troubleshooting for the trust shim ([85accfd](https://github.com/GlueOps/codespaces/commit/85accfdc2c2586cac53e33e78a0af6394c21d449))


### Code Refactoring

* use the native --disable-workspace-trust flag via a launcher shim ([769080c](https://github.com/GlueOps/codespaces/commit/769080cc9c9ff9209888b1dd283905c40865d30b))

## [0.150.0](https://github.com/GlueOps/codespaces/compare/v0.149.0...v0.150.0) (2026-07-27)


### Features

* add cde-init CDE bootstrap (gh auth, repo clone, AutoGlue) ([db221fe](https://github.com/GlueOps/codespaces/commit/db221fe0a6381e49f819c42090111b5242a741c0))


### Bug Fixes

* harden cde-init/cde-boot bootstrap ([e0fea27](https://github.com/GlueOps/codespaces/commit/e0fea27a2ab935dd31299669b78063cea1482bfd))


### Miscellaneous Chores

* **fallback:** update actions/checkout ([1bdea69](https://github.com/GlueOps/codespaces/commit/1bdea695359b14567dd41459b2bf014bc3e36ae5))

## [0.149.0](https://github.com/GlueOps/codespaces/compare/v0.148.0...v0.149.0) (2026-07-27)


### Features

* load env vars into dev container via --env-file #minor ([7854331](https://github.com/GlueOps/codespaces/commit/78543311b3502d6b37e93b64750cfcddc7714d63))
* update hashicorp/setup-packer to v3.4.0 #minor ([#528](https://github.com/GlueOps/codespaces/issues/528)) ([eab7f33](https://github.com/GlueOps/codespaces/commit/eab7f338caa489b2d30fbe35f40c7ce671404786))


### Miscellaneous Chores

* **fallback:** update docker/login-action ([45ffd5f](https://github.com/GlueOps/codespaces/commit/45ffd5fd8bf1740aa4701f84a8a544e4fba3772b))
* **patch:** update argoproj/argo-cd to v3.3.12 #patch ([94a9227](https://github.com/GlueOps/codespaces/commit/94a9227164cf950a457f15086f9afa04fa25ac35))
* **patch:** update databus23/helm-diff to v3.15.10 #patch ([bc5a38a](https://github.com/GlueOps/codespaces/commit/bc5a38aab0a2a7a9026115585d0adb5159731384))
* **patch:** update opentofu/opentofu to v1.11.11 #patch ([aad2f99](https://github.com/GlueOps/codespaces/commit/aad2f99ada56d5f421e925c50f2b20265a73772d))

## [0.148.0](https://github.com/GlueOps/codespaces/compare/v0.147.0...v0.148.0) (2026-07-11)


### Features

* disable VS Code Workspace Trust in the image ([86a5552](https://github.com/GlueOps/codespaces/commit/86a555259f8cadefa12afc2be3d62e49c25ace54))

## [0.147.0](https://github.com/GlueOps/codespaces/compare/v0.146.1...v0.147.0) (2026-07-11)


### Features

* pass code tunnel/serve-web through; harden socket probe ([a0769ed](https://github.com/GlueOps/codespaces/commit/a0769ed8a670c170da183d0b6a90907eb225d0a4))


### Bug Fixes

* make `code <file>` work in serve-web terminals ([93437d7](https://github.com/GlueOps/codespaces/commit/93437d7e57b723d332296081a6fcf07aaecde8ab))
* recover `code` from stale IPC socket after reconnect ([1731ce9](https://github.com/GlueOps/codespaces/commit/1731ce9c4b80d4a4ee281f620012c9d3f0f101c4))
* require the resolved `code` shim to be executable ([017e29f](https://github.com/GlueOps/codespaces/commit/017e29f032f4951373d9b3c21e620ebc83d666eb))
* route `code` to the newest live window socket (tmux fix) ([904829c](https://github.com/GlueOps/codespaces/commit/904829c8aebfb6971b20815ff21b6a9a3d3d52a2))

## [0.146.1](https://github.com/GlueOps/codespaces/compare/v0.146.0...v0.146.1) (2026-07-10)


### Miscellaneous Chores

* **main:** release 0.146.0 ([#517](https://github.com/GlueOps/codespaces/issues/517)) ([94fb1b1](https://github.com/GlueOps/codespaces/commit/94fb1b158804d24fd0455299cc6e125048a829e4))

## [0.146.0](https://github.com/GlueOps/codespaces/compare/v0.145.0...v0.146.0) (2026-07-10)


### Features

* update derailed/k9s to v0.51.0 #minor ([#514](https://github.com/GlueOps/codespaces/issues/514)) ([6a72a8c](https://github.com/GlueOps/codespaces/commit/6a72a8cb27d77d0e56743654b713b37ea03f0c6e))
* update hashicorp/setup-packer to v3.3.0 #minor ([#507](https://github.com/GlueOps/codespaces/issues/507)) ([7430c10](https://github.com/GlueOps/codespaces/commit/7430c10b48dfe8ee54e3419dc50bd29ffbbd9fdb))
* update k3d-io/k3d to v5.9.0 #minor ([#509](https://github.com/GlueOps/codespaces/issues/509)) ([c1fd943](https://github.com/GlueOps/codespaces/commit/c1fd943e8be68c35d30ec7f09a9819b985b04267))
* update kubernetes-sigs/kind to v0.32.0 #minor ([#510](https://github.com/GlueOps/codespaces/issues/510)) ([d8b5b82](https://github.com/GlueOps/codespaces/commit/d8b5b8201a386f1237553596646fa4acdce1a1dd))
* update vscode to launch with a dark profile theme by default ([#513](https://github.com/GlueOps/codespaces/issues/513)) ([edf1202](https://github.com/GlueOps/codespaces/commit/edf12023cb0501c60de09c88af6977f73242215e))


### Miscellaneous Chores

* **fallback:** update docker/login-action ([#506](https://github.com/GlueOps/codespaces/issues/506)) ([ec2ce6c](https://github.com/GlueOps/codespaces/commit/ec2ce6c7d8a804dc0752f746aef52a511925da87))
* **fallback:** update docker/login-action ([#511](https://github.com/GlueOps/codespaces/issues/511)) ([813f6dc](https://github.com/GlueOps/codespaces/commit/813f6dcecc7032ba418e657d9fccfcb613c16f1e))
* **fallback:** update docker/login-action ([#516](https://github.com/GlueOps/codespaces/issues/516)) ([8442e02](https://github.com/GlueOps/codespaces/commit/8442e02c4b1bd3a10ac8e215e2c0872cd24602f6))
* **patch:** update databus23/helm-diff to v3.15.8 #patch ([#512](https://github.com/GlueOps/codespaces/issues/512)) ([d8caa8e](https://github.com/GlueOps/codespaces/commit/d8caa8e155b04a685344de01d622be97c925daa0))
* **patch:** update hashicorp/packer to v1.15.4 #patch ([#486](https://github.com/GlueOps/codespaces/issues/486)) ([d18c92f](https://github.com/GlueOps/codespaces/commit/d18c92fd01a280498036ebb61ff22897535d93e4))

## [0.145.0](https://github.com/GlueOps/codespaces/compare/v0.144.0...v0.145.0) (2026-07-01)


### Features

* install claude code cli in devcontainer image ([#504](https://github.com/GlueOps/codespaces/issues/504)) ([bbb22df](https://github.com/GlueOps/codespaces/commit/bbb22df437ed62e195a8590bb84fe4805d984e9d))

## [0.144.0](https://github.com/GlueOps/codespaces/compare/v0.143.0...v0.144.0) (2026-07-01)


### Features

* install cloudflared in devcontainer image ([#503](https://github.com/GlueOps/codespaces/issues/503)) ([0329d3d](https://github.com/GlueOps/codespaces/commit/0329d3def8a936a00e48e9bca0e00686881f141f))
* update argoproj/argo-cd to v3.3.11 #minor ([#448](https://github.com/GlueOps/codespaces/issues/448)) ([5d3b5a0](https://github.com/GlueOps/codespaces/commit/5d3b5a0192a5f50455f930a989ba3b218b1ac5f4))
* update helm/helm to v3.20.2 #minor ([#438](https://github.com/GlueOps/codespaces/issues/438)) ([ee4ab40](https://github.com/GlueOps/codespaces/commit/ee4ab409d151ff3d58a0750712e8d1f113d41678))
* update kubernetes-sigs/krew to v0.5.0 #minor ([#498](https://github.com/GlueOps/codespaces/issues/498)) ([3042ced](https://github.com/GlueOps/codespaces/commit/3042ced619f6a03603087a724810c038db718d60))


### Miscellaneous Chores

* **fallback:** update actions/checkout ([#488](https://github.com/GlueOps/codespaces/issues/488)) ([6ffa0f5](https://github.com/GlueOps/codespaces/commit/6ffa0f52fa8f61954a2dc6278672097a433ac2ea))
* **fallback:** update devcontainers/ci ([#487](https://github.com/GlueOps/codespaces/issues/487)) ([3eee3a5](https://github.com/GlueOps/codespaces/commit/3eee3a5c22c4a7aeb7a7ae8b4d95592efa6bbe81))
* **fallback:** update glueops/github-workflows ([#499](https://github.com/GlueOps/codespaces/issues/499)) ([43882b4](https://github.com/GlueOps/codespaces/commit/43882b47f1da4137faa512f875b77fe03cc69730))


### Continuous Integration

* add release-please ([#501](https://github.com/GlueOps/codespaces/issues/501)) ([da6f1ed](https://github.com/GlueOps/codespaces/commit/da6f1ed37fdba1adb3b0c3cbb67a503e7fb350f0))
