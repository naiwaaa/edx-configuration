# configuration

Configuration used to deploy Open edX platform.

## Deployment

```sh
# install and enable open-edx-prod-configs plugin
make install

# rebuild the Open Edx image
make rebuild-openedx

# restart the platform
make restart
```

## For Developers

### Install plugins for testing

#### Using Makefile

- Install `open-edx-dev-configs`:

  ```sh
  make dev
  ```

  The above command can be decomposed into seven steps:

  ```sh
  # check for syntax errors in a YAML file
  make lint

  # disable enabled open-edx-dev-configs and open-edx-prod-configs plugins
  make disable-all

  # install and enable the plugin
  make _install ENV=dev

  # apply changes
  make update

  # check for syntax errors in tutor configuration files
  make test

  # restart an existing platform
  make restart
  ```

- Install `open-edx-prod-configs`:

  ```sh
  make prod
  ```

- Run `make help` for more information on supported commands.

#### Manual

- Install plugins:

  ```sh
  # for dev environment only
  tutor plugins install ./configs.dev.yml

  # for prod environment only
  tutor plugins install ./configs.prod.yml
  ```

- Check if plugin is installed:

  ```sh
  tutor plugins list
  ```

- Enable plugins:

  ```sh
  tutor plugins enable <>
  ```

- Update environment to apply changes from plugins:

  ```sh
  tutor config save
  ```

- Restart platform:

  ```sh
  tutor local stop && tutor local start --detach
  ```

## Enable Google OAuth for Testing

1. Go to `local.overhang.io/admin/third_party_auth/oauth2providerconfig/`
2. Select `Add Provider Configuration (OAuth)`
3. Select `Enabled` and fill these information:
   - Icon Class: `fa-google`
   - Name: Google
   - Backend name: `google-oauth2`
   - Select **Visible**
   - Select **Site**
   - Enable the following features:
     - Skip email verification
     - Send welcome email
     - Send to registration first
     - Sync learner profile data
   - Client ID: `632544093752-2fllgn6bcqe67cq3rsoqk0if874tg089.apps.googleusercontent.com`
4. Select `Save`

Visit
[here](https://edx.readthedocs.io/projects/edx-installing-configuring-and-running/en/open-release-koa.master/configuration/tpa/tpa_integrate_open/tpa_oauth.html#configure-open-edx-)
for more information.

## Notes

- Run `make lint` and fix any linting errors in plugin YAML files.

- Run `make test` to check for syntax errors in `tutor` configuration files after apply
  the plugins.

- `configs.dev.yml` - configs are used in the development environment only.

- `configs.prod.yml` - configs are used in the production environment. It must be tested
  carefully in `dev` environment and before merge to `master` branch.

- [YAML Plugin Development](https://docs.tutor.overhang.io/plugins/gettingstarted.html#yaml-file)

- [YAML Plugin Examples](https://docs.tutor.overhang.io/plugins/examples.html#examples-of-tutor-plugins)

- YAML Plugin Templates

  Please refer to
  [`tutor` Plugin API](https://docs.tutor.overhang.io/plugins/api.html#plugin-api) for
  more information.

  ```yaml
  name: yaml-template
  version: 0.0.1
  # modify existing/add new configuration to `tutor/config.yml`
  config:
    add:
      # add new YAML_TEMPLATE_SECRET_KEY config
      "SECRET_KEY": "{{ 8|random_string }}"
    set:
      # Please be **careful** when using this `config/set` rule.
      # Any key used here should be defined in both `dev` and `prod` configs
      # for consistency purposes and preventing broken the system.

      # overwrite `tutor` CONTACT_EMAIL config
      "CONTACT_EMAIL": "contact@openedx.com"
      # overwrite `tutor` LANGUAGE_CODE config
      "LANGUAGE_CODE": "jp"

  # modify the rendered environment templates
  patches:
    common-env-features: |
      "SKIP_EMAIL_VALIDATION": false
  ```

- List of the [patches](https://docs.tutor.overhang.io/plugins/api.html#patches) that
  `tutor` supported:

  ```sh
  k8s-ingress-rules
  k8s-ingress-tls-hosts
  k8s-jobs
  k8s-services
  k8s-volumes
  k8s-deployments-nginx-volume-mounts
  k8s-deployments-nginx-volumes
  k8s-deployments

  proxy-apache
  proxy-nginx

  local-docker-compose-lms-dependencies
  local-docker-compose-cms-dependencies
  local-docker-compose-services
  local-docker-compose-nginx-aliases
  local-docker-compose-nginx-volumes
  local-docker-compose-prod-services
  local-docker-compose-jobs-services

  https-create

  kustomization-resources
  kustomization-commonlabels
  kustomization-configmapgenerator
  kustomization

  local-docker-compose-dev-services

  openedx-dockerfile-pre-assets
  openedx-dockerfile

  openedx-common-settings                # goes to "{cms,lms}/{production,development}.py`
  openedx-cms-common-settings            # goes to "cms/{production,development}.py`
  openedx-lms-common-settings            # goes to "lms/{production,development}.py`

  openedx-development-settings           # goes to `{cms,lms}/development.py`
  openedx-cms-development-settings       # goes to `cms/development.py`
  openedx-lms-development-settings       # goes to `lms/development.py`

  openedx-cms-production-settings        # goes to `cms/production.py`
  openedx-lms-production-settings        # goes to `lms/production.py`

  common-env-features                    # goes to `{cms,lms}.env.json/features`
  cms-env-features                       # goes to `cms.env.json/features`
  lms-env-features                       # goes to `lms.env.json/features`

  cms-env                                # goes to `cms.env.json`
  lms-env                                # goes to `lms.env.json`

  openedx-auth                           # goes to `partials/auth.json`

  nginx-extra
  ```
