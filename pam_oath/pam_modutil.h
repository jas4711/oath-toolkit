#ifndef PAM_MODUTIL_H
# define PAM_MODUTIL_H

# ifdef HAVE_SECURITY_PAM_APPL_H
#  include <security/pam_appl.h>
# endif

# ifdef HAVE_SECURITY_PAM_MODULES_H
#  include <security/pam_modules.h>
# endif

# ifdef HAVE_SECURITY_PAM_MODUTIL_H
#  include <security/pam_modutil.h>
# else

#  include <pwd.h>

struct passwd *pam_modutil_getpwnam (pam_handle_t * pamh, const char *user);

# endif
#endif
