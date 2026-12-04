// Supabase Edge Function: send-slip-email
// Dispatches the official Nvidia Market HTML transaction slip to the customer's email
// using Resend (set RESEND_API_KEY in Supabase Edge Function secrets) and records
// the delivery audit trail in public.slip_email_dispatches.

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

interface SlipEmailPayload {
  slip_id: string;
  transaction_id: string;
  slip_number: string;
  recipient_email: string;
  recipient_name: string;
  subject: string;
  html: string;
  text: string;
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  try {
    const body = (await req.json()) as SlipEmailPayload;
    const resendKey = Deno.env.get('RESEND_API_KEY') ?? '';
    const fromEmail =
      Deno.env.get('NVIDIA_MARKET_FROM_EMAIL') ??
      'Nvidia Market <onboarding@resend.dev>';

    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
    const supabase =
      supabaseUrl && serviceRoleKey
        ? createClient(supabaseUrl, serviceRoleKey)
        : null;

    if (!body.recipient_email || !body.recipient_email.includes('@')) {
      return new Response(
        JSON.stringify({ delivered: false, error: 'Valid recipient email is required.' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      );
    }

    let delivered = false;
    let providerMessageId = '';
    let errorMessage = '';

    if (resendKey) {
      const res = await fetch('https://api.resend.com/emails', {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${resendKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          from: fromEmail,
          to: [body.recipient_email],
          subject: body.subject,
          html: body.html,
          text: body.text,
        }),
      });

      const resData = await res.json();
      if (res.ok && resData?.id) {
        delivered = true;
        providerMessageId = String(resData.id);
      } else {
        errorMessage = resData?.message ?? `Email provider returned HTTP ${res.status}`;
      }
    } else {
      errorMessage = 'RESEND_API_KEY secret not configured on Supabase Edge Function.';
    }

    if (supabase && body.slip_id && body.transaction_id) {
      await supabase.rpc('record_slip_email_dispatch', {
        p_slip_id: body.slip_id,
        p_transaction_id: body.transaction_id,
        p_recipient_email: body.recipient_email,
        p_recipient_name: body.recipient_name ?? '',
        p_subject: body.subject,
        p_channel: delivered ? 'edge_smtp' : 'in_app_archive',
        p_status: delivered ? 'sent' : 'archived',
        p_provider_message_id: providerMessageId,
        p_email_html: body.html,
        p_email_text: body.text,
        p_error_message: errorMessage,
      });
    }

    return new Response(
      JSON.stringify({
        delivered,
        provider_message_id: providerMessageId,
        status: delivered ? 'sent' : 'archived',
        message: delivered
          ? `Official slip emailed to ${body.recipient_email}`
          : errorMessage,
      }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ delivered: false, error: String(err) }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
    );
  }
});
