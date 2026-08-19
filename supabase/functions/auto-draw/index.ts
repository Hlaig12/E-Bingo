// Setup type definitions for built-in Supabase Runtime APIs
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.49.8";
console.info('Auto-draw function initialized');

interface DrawPayload {
  matchId: number;
}

Deno.serve(async (req: Request) => {
  const headers = {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
    "Content-Type": "application/json"
  };

  if (req.method === "OPTIONS") return new Response(null, { headers });
  if (req.method !== "POST") return new Response(JSON.stringify({ error: "Method not allowed" }), { status: 405, headers });

  try {
    const { matchId }: DrawPayload = await req.json();
    const supabase = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);

    const { data: match } = await supabase.from('matches').select('*').eq('id', matchId).single();
    if (!match || match.draw_completed) return new Response(JSON.stringify({ message: "Already completed" }), { headers });

    const { data: tickets } = await supabase.from('tickets').select('*').eq('match_id', matchId);
    if (!tickets || tickets.length === 0) {
      await supabase.from('matches').update({ status: 'closed', draw_completed: true, completed_at: new Date().toISOString() }).eq('id', matchId);
      return new Response(JSON.stringify({ message: "No tickets" }), { headers });
    }

    const drawnNumbers: number[] = [];
    let winnerFound = false;
    let winnerTicket: any = null;
    const numbers = Array.from({ length: 50 }, (_, i) => i + 1);

    for (let i = 0; i < 50; i++) {
      if (winnerFound) break;

      const randomIndex = Math.floor(Math.random() * numbers.length);
      const number = numbers[randomIndex];
      numbers.splice(randomIndex, 1);
      drawnNumbers.push(number);

      // Save to draws table
      await supabase.from('draws').insert({ match_id: matchId, number });

      // Check each ticket for win condition
      for (const ticket of tickets) {
        const ticketNumbers = ticket.numbers ?? [];
        const allNumbersDrawn = ticketNumbers.every((n: number) => drawnNumbers.includes(n));

        if (allNumbersDrawn) {
          winnerFound = true;
          winnerTicket = ticket;
          break;
        }
      }

      // ⏱️ ၅ စက္ကန့်တိတိ စောင့်ရန်
      if (!winnerFound) {
        await new Promise(resolve => setTimeout(resolve, 3000));
      }
    }

    // Save winner if found
    if (winnerFound && winnerTicket) {
      const { data: user } = await supabase.from('profiles').select('name').eq('id', winnerTicket.user_id).single();
      
      await supabase.from('winners').insert({
        match_id: matchId,
        match_number: match.match_number,
        ticket_id: winnerTicket.id,
        user_id: winnerTicket.user_id,
        user_name: user?.name || 'Unknown',
        ticket_numbers: winnerTicket.numbers,
        drawn_numbers: drawnNumbers,
        prize_amount: 0,
        prize_paid: false,
        created_at: new Date().toISOString()
      });
    }

    // Always complete match when loop finishes or winner found
    await supabase.from('matches').update({ 
      status: 'closed', 
      draw_completed: true, 
      completed_at: new Date().toISOString() 
    }).eq('id', matchId);

    return new Response(JSON.stringify({ success: true, winnerFound }), { headers });
  } catch (error: any) {
    return new Response(JSON.stringify({ error: error.message }), { status: 500, headers });
  }
});