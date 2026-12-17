DO $$
DECLARE
  _function regprocedure;
BEGIN
  _function := to_regprocedure('public.verify_mfa_token(uuid,text)');
  IF _function IS NOT NULL THEN
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', _function);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', _function);
  END IF;

  _function := to_regprocedure('public.verify_mfa_code(uuid,text)');
  IF _function IS NOT NULL THEN
    EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon, authenticated', _function);
    EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO service_role', _function);
  END IF;

  IF EXISTS (
    SELECT 1
    FROM pg_type t
    JOIN pg_namespace n ON n.oid = t.typnamespace
    WHERE n.nspname = 'public' AND t.typname = 'app_role'
  ) THEN
    _function := to_regprocedure('public.has_role(uuid,public.app_role)');
    IF _function IS NOT NULL THEN
      EXECUTE $definition$
        CREATE OR REPLACE FUNCTION public.has_role(_user_id UUID, _role public.app_role)
        RETURNS BOOLEAN
        LANGUAGE SQL
        STABLE
        SECURITY DEFINER
        SET search_path = public
        AS $body$
          SELECT auth.uid() IS NOT NULL
            AND auth.uid() = _user_id
            AND EXISTS (
              SELECT 1
              FROM public.user_roles
              WHERE user_id = _user_id
                AND role = _role
            )
        $body$
      $definition$;
      EXECUTE format('REVOKE ALL ON FUNCTION %s FROM PUBLIC, anon', _function);
      EXECUTE format('GRANT EXECUTE ON FUNCTION %s TO authenticated, service_role', _function);
    END IF;
  END IF;
END $$;