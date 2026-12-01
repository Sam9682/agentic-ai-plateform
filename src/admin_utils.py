"""Admin-rights resolution shared by routes and templates.

A user has admin rights when it is the built-in ``admin`` account or when its
``users.is_admin`` flag is set (granted from the Utilisateurs panel).
"""

import logging

logger = logging.getLogger(__name__)

BUILTIN_ADMIN_USERNAME = 'admin'


def is_admin_username(username):
    """Return True when ``username`` has admin rights."""
    if not username:
        return False
    if username == BUILTIN_ADMIN_USERNAME:
        return True
    from .database_postgres import db_manager  # deferred: avoid import cycles
    try:
        row = db_manager.execute_query(
            'SELECT is_admin FROM users WHERE username = %s',
            (username,), fetch_one=True
        )
    except Exception as e:  # column missing before migration, DB hiccup...
        logger.warning(f"Admin flag lookup failed for '{username}': {e}")
        return False
    return bool(row and row[0])


def is_admin_user_id(user_id):
    """Return True when the user with ``user_id`` has admin rights."""
    if not user_id:
        return False
    from .database_postgres import db_manager
    try:
        row = db_manager.execute_query(
            'SELECT username, is_admin FROM users WHERE id = %s',
            (user_id,), fetch_one=True
        )
    except Exception as e:
        logger.warning(f"Admin flag lookup failed for user id {user_id}: {e}")
        row = db_manager.execute_query(
            'SELECT username, FALSE FROM users WHERE id = %s',
            (user_id,), fetch_one=True
        )
    return bool(row and (row[0] == BUILTIN_ADMIN_USERNAME or row[1]))
