# For automated testing
$env:PSDIFY_TEST_CLOUD_PROD_SERVER = "https://cloud.dify.ai/"
$env:PSDIFY_TEST_CLOUD_PROD_API_SERVER = "https://api.dify.ai/"
$env:PSDIFY_TEST_ACCESS_TOKEN = ""  # DO NOT USE PRODUCTION ACCOUNT. ALL APPS AND DATASETS WILL BE DELETED DURING TESTING. Leave empty to paste it when tests start
$env:PSDIFY_TEST_CSRF_TOKEN = ""  # DO NOT USE PRODUCTION ACCOUNT. ALL APPS AND DATASETS WILL BE DELETED DURING TESTING. Leave empty to paste it when tests start

# For manual testing
## Test mode: "community" or "cloud"
$env:PSDIFY_TEST_MODE = "community"
$env:PSDIFY_TEST_VERSION = "1.0.0"  # Version of Dify to be tested in community mode
$env:PSDIFY_TEST_ENV_FILE = "env_release.env"  # The name of the environment file for dify instance in community mode. Set "none" for no environment file
$env:PSDIFY_TEST_EMAIL = ""  # The email address to be used for logging in to Dify cloud

# Place the Dify instances for community mode in the WSL distribution instead of Tests/Assets (optional)
# Docker Desktop must be integrated with the distribution. The file system of WSL is much faster than Windows directories.
# $env:PSDIFY_TEST_WSL_DISTRO = "Ubuntu"
# $env:PSDIFY_TEST_WSL_ROOT = "/root/psdify-test"  # Default. The commands are invoked in the distribution as root

# General test settings
## OpenAI API key 
$env:PSDIFY_TEST_OPENAI_KEY = ""
